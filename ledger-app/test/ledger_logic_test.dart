import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:inca_ledger/models/ledger_models.dart';
import 'package:inca_ledger/services/balance_chain.dart';
import 'package:inca_ledger/services/database_service.dart';
import 'package:inca_ledger/services/export_service.dart';
import 'package:inca_ledger/services/photo_service.dart';
import 'package:inca_ledger/utils/formatters.dart';

void main() {
  group('Formatters', () {
    test('formatUsd formats positive, negative, thousands, and showPlus', () {
      expect(formatUsd(0), '\$0,00');
      expect(formatUsd(177750), '\$1\u00A0777,50');
      expect(formatUsd(-2275), '-\$22,75');
      expect(formatUsd(30000, showPlus: true), '+\$300,00');
      expect(formatUsd(-16825, showPlus: true), '-\$168,25');
      expect(formatUsd(0, showPlus: true), '\$0,00');
    });

    test('parseUsdToCents accepts commas, dots, spaces, and negatives', () {
      expect(parseUsdToCents('1 777,50'), 177750);
      expect(parseUsdToCents('\$292.5'), 29250);
      expect(parseUsdToCents('-22,75', allowNegative: true), -2275);
      expect(parseUsdToCents('-22,75', allowNegative: false), isNull);
      expect(parseUsdToCents('1\u00A0900,00'), 190000);
      expect(parseUsdToCents('1,234.56'), 123456);
      expect(parseUsdToCents('1.234,56'), 123456);
      expect(parseUsdToCents(''), isNull);
      expect(parseUsdToCents('abc'), isNull);
    });
  });

  group('2026 Seed Data & Balance Chain', () {
    test('exact Excel figures reconcile across all three 2026 periods', () {
      final chain = SeedData2026.buildInMemorySummaries();
      expect(chain.length, 3);

      final feb = chain[0];
      expect(feb.period.name, 'февраль 26');
      expect(feb.period.openingBalanceCents, -2275);
      expect(feb.totalExpenseCents, 19400);
      expect(feb.totalIncomeCents, 30000);
      expect(feb.calculatedBalanceCents, 8325);
      expect(feb.period.actualBalanceCents, 8325);
      expect(feb.differenceCents, 0);
      expect(feb.isBalanced, isTrue);
      expect(feb.period.isApproved, isTrue);

      final mar = chain[1];
      expect(mar.period.name, 'март 26');
      expect(mar.period.openingBalanceCents, 8325);
      expect(mar.openingIsLocked, isTrue);
      expect(mar.totalExpenseCents, 24500);
      expect(mar.totalIncomeCents, 30000);
      expect(mar.calculatedBalanceCents, 13825);
      expect(mar.period.actualBalanceCents, 13825);
      expect(mar.differenceCents, 0);
      expect(mar.isBalanced, isTrue);
      expect(mar.period.isApproved, isTrue);

      final aprOct = chain[2];
      expect(aprOct.period.name, 'апрель-октябрь 26');
      expect(aprOct.period.openingBalanceCents, 13825);
      expect(aprOct.openingIsLocked, isTrue);
      expect(aprOct.totalExpenseCents, 177750);
      expect(aprOct.totalIncomeCents, 210000);
      expect(aprOct.calculatedBalanceCents, 46075);
      expect(aprOct.period.actualBalanceCents, 29250);
      expect(aprOct.differenceCents, -16825);
      expect(aprOct.hasDiscrepancy, isTrue);
      expect(aprOct.period.isApproved, isFalse);
    });

    test('inherits calculated closing balance and locks after approval', () {
      const ts = '2026-11-01T00:00:00Z';
      const p1 = LedgerPeriod(
        id: 1,
        name: 'п1',
        year: 2026,
        sortOrder: 1,
        openingBalanceCents: 10000,
        actualBalanceCents: 5000, // Deliberately differs from calculated 15000
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      const p2 = LedgerPeriod(
        id: 2,
        name: 'п2',
        year: 2026,
        sortOrder: 2,
        openingBalanceCents: 999, // Should be overridden by p1 calculated 15000
        actualBalanceCents: null,
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      const tx1 = LedgerTransaction(
        id: 1,
        periodId: 1,
        type: TransactionType.income,
        categoryId: 1,
        categoryName: 'Андрей',
        amountCents: 5000,
        comment: null,
        photoPath: null,
        entryDate: null,
        sortOrder: 1,
        createdAt: ts,
      );

      final unapprovedChain = computePeriodChain([p1, p2], {1: [tx1], 2: []});
      expect(unapprovedChain[1].period.openingBalanceCents, 15000);
      expect(unapprovedChain[1].openingIsLocked, isFalse);

      // Approve p1 locking 15000; even if someone passed a mutated tx list in memory,
      // lockedClosingCents stays pinned for p2.
      final p1Approved = p1.copyWith(isApproved: true, lockedClosingCents: 15000);
      const tx1Extra = LedgerTransaction(
        id: 2,
        periodId: 1,
        type: TransactionType.expense,
        categoryId: 1,
        categoryName: 'Тест',
        amountCents: 2000,
        comment: null,
        photoPath: null,
        entryDate: null,
        sortOrder: 2,
        createdAt: ts,
      );
      final lockedChain = computePeriodChain([p1Approved, p2], {1: [tx1, tx1Extra], 2: []});
      expect(lockedChain[1].period.openingBalanceCents, 15000);
      expect(lockedChain[1].openingIsLocked, isTrue);
    });
  });

  group('Photo Compression', () {
    test('resizes 2400x1600 down to 1200x800', () {
      final large = img.Image(width: 2400, height: 1600);
      img.fill(large, color: img.ColorRgb8(61, 27, 110));
      final rawBytes = Uint8List.fromList(img.encodeJpg(large, quality: 90));

      final result = compressPhotoBytes(rawBytes, maxLongSide: 1200, quality: 82);
      expect(result.width, 1200);
      expect(result.height, 800);
      expect(result.bytes, isNotEmpty);

      final decoded = img.decodeImage(result.bytes);
      expect(decoded, isNotNull);
      expect(decoded!.width, 1200);
      expect(decoded.height, 800);
    });

    test('resizes portrait 1500x3000 down to 600x1200', () {
      final tall = img.Image(width: 1500, height: 3000);
      final rawBytes = Uint8List.fromList(img.encodePng(tall));
      final result = compressPhotoBytes(rawBytes, maxLongSide: 1200, quality: 82);
      expect(result.width, 600);
      expect(result.height, 1200);
    });

    test('does not upscale 800x600 image', () {
      final small = img.Image(width: 800, height: 600);
      final rawBytes = Uint8List.fromList(img.encodeJpg(small, quality: 85));
      final result = compressPhotoBytes(rawBytes, maxLongSide: 1200, quality: 82);
      expect(result.width, 800);
      expect(result.height, 600);
    });
  });

  group('Exports', () {
    test('generateExcelBytes creates expected sheets for 2026 seed data', () {
      final chain = SeedData2026.buildInMemorySummaries();
      final bytes = generateExcelBytes(chain, annualYear: 2026);
      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys, contains('февраль 26'));
      expect(decoded.tables.keys, contains('март 26'));
      expect(decoded.tables.keys, contains('апрель-октябрь 26'));
      expect(decoded.tables.keys, contains('Год 2026'));
    });

    test('generatePdfBytes creates valid PDF with Cyrillic fonts', () async {
      final chain = SeedData2026.buildInMemorySummaries();
      final fontRegular = await File('assets/fonts/DejaVuSans.ttf').readAsBytes();
      final fontBold = await File('assets/fonts/DejaVuSans-Bold.ttf').readAsBytes();
      final logo = await File('assets/images/inca_mark.png').readAsBytes();

      final bytes = await generatePdfBytes(
        chain,
        fontRegular: Uint8List.fromList(fontRegular),
        fontBold: Uint8List.fromList(fontBold),
        logoBytes: Uint8List.fromList(logo),
        includePhotos: false,
        annualYear: 2026,
      );
      expect(bytes.length, greaterThan(1000));
      final header = String.fromCharCodes(bytes.take(5));
      expect(header, '%PDF-');
    });

    test('generateTextReport produces readable Russian summary', () {
      final chain = SeedData2026.buildInMemorySummaries();
      final text = generateTextReport([chain.last]);
      expect(text, contains('апрель-октябрь 26'));
      expect(text, contains('\$460,75'));
      expect(text, contains('-\$168,25'));
      expect(text, contains('страховка Лена'));
    });
  });
}
