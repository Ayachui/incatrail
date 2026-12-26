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
import 'package:inca_ledger/services/update_service.dart';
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

  group('Full 2026 Seed Data & Discrepancy Continuity', () {
    test('exact Excel figures reconcile across all 5 periods of 2026', () {
      final chain = SeedData2026.buildInMemorySummaries();
      expect(chain.length, 5);

      // 1. январь 26
      final jan = chain[0];
      expect(jan.period.name, 'январь 26');
      expect(jan.period.openingBalanceCents, 7923);
      expect(jan.totalExpenseCents, 30198);
      expect(jan.totalIncomeCents, 20000);
      expect(jan.calculatedBalanceCents, -2275);
      expect(jan.period.actualBalanceCents, -2275);
      expect(jan.differenceCents, 0);
      expect(jan.isBalanced, isTrue);
      expect(jan.period.isApproved, isTrue);

      // 2. февраль 26
      final feb = chain[1];
      expect(feb.period.name, 'февраль 26');
      expect(feb.period.openingBalanceCents, -2275);
      expect(feb.openingIsLocked, isTrue);
      expect(feb.totalExpenseCents, 19400);
      expect(feb.totalIncomeCents, 30000);
      expect(feb.calculatedBalanceCents, 8325);
      expect(feb.period.actualBalanceCents, 8325);
      expect(feb.differenceCents, 0);
      expect(feb.isBalanced, isTrue);
      expect(feb.period.isApproved, isTrue);

      // 3. март 26
      final mar = chain[2];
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

      // 4. апрель-октябрь 26 (discrepancy -$168.25 absorbed into accepted closing $292.50)
      final aprOct = chain[3];
      expect(aprOct.period.name, 'апрель-октябрь 26');
      expect(aprOct.period.openingBalanceCents, 13825);
      expect(aprOct.openingIsLocked, isTrue);
      expect(aprOct.totalExpenseCents, 177750);
      expect(aprOct.totalIncomeCents, 210000);
      expect(aprOct.calculatedBalanceCents, 46075);
      expect(aprOct.period.actualBalanceCents, 29250);
      expect(aprOct.differenceCents, -16825);
      expect(aprOct.acceptedClosingCents, 29250);
      expect(aprOct.closingForChainCents, 29250);
      expect(aprOct.hasDiscrepancy, isTrue);
      expect(aprOct.period.isApproved, isTrue);

      // 5. ноябрь-декабрь 26 (inherits $292.50 so Nov-Dec balances cleanly!)
      final novDec = chain[4];
      expect(novDec.period.name, 'ноябрь-декабрь 26');
      expect(novDec.period.openingBalanceCents, 29250);
      expect(novDec.openingIsLocked, isTrue);
      expect(novDec.previousDiscrepancyCents, -16825);
      expect(novDec.totalExpenseCents, 175300);
      expect(novDec.totalIncomeCents, 360400);
      expect(novDec.calculatedBalanceCents, 214350);
      expect(novDec.period.actualBalanceCents, 214350);
      expect(novDec.differenceCents, 0);
      expect(novDec.isBalanced, isTrue);
      expect(novDec.period.isApproved, isFalse);

      // Annual equation reconciles to the exact cent
      final sumIncome = chain.fold<int>(0, (a, s) => a + s.totalIncomeCents);
      final sumExpense = chain.fold<int>(0, (a, s) => a + s.totalExpenseCents);
      final sumDiff = chain.fold<int>(0, (a, s) => a + (s.differenceCents ?? 0));
      expect(sumIncome, 650400);
      expect(sumExpense, 427148);
      expect(sumDiff, -16825);
      expect(jan.period.openingBalanceCents + sumIncome - sumExpense + sumDiff, 214350);
    });

    test('absorbs both negative and positive discrepancies, and falls back when actual is null', () {
      const ts = '2026-11-01T00:00:00Z';
      const p1Neg = LedgerPeriod(
        id: 1,
        name: 'п1',
        year: 2026,
        sortOrder: 1,
        openingBalanceCents: 10000,
        actualBalanceCents: 12000, // calculated 15000, diff -3000
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      const p2Pos = LedgerPeriod(
        id: 2,
        name: 'п2',
        year: 2026,
        sortOrder: 2,
        openingBalanceCents: 0,
        actualBalanceCents: 13500, // opening 12000 + 0 - 0 = 12000, diff +1500
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      const p3Null = LedgerPeriod(
        id: 3,
        name: 'п3',
        year: 2026,
        sortOrder: 3,
        openingBalanceCents: 0,
        actualBalanceCents: null, // fallback to calculated
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      const p4 = LedgerPeriod(
        id: 4,
        name: 'п4',
        year: 2026,
        sortOrder: 4,
        openingBalanceCents: 0,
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
      const tx3 = LedgerTransaction(
        id: 2,
        periodId: 3,
        type: TransactionType.expense,
        categoryId: 1,
        categoryName: 'Старлинк',
        amountCents: 2500,
        comment: null,
        photoPath: null,
        entryDate: null,
        sortOrder: 1,
        createdAt: ts,
      );

      final chain = computePeriodChain([p1Neg, p2Pos, p3Null, p4], {
        1: [tx1],
        2: [],
        3: [tx3],
        4: [],
      });
      expect(chain[0].differenceCents, -3000);
      expect(chain[1].period.openingBalanceCents, 12000);
      expect(chain[1].differenceCents, 1500);
      expect(chain[2].period.openingBalanceCents, 13500);
      expect(chain[2].acceptedClosingCents, 11000);
      expect(chain[3].period.openingBalanceCents, 11000);
    });

    test('locks accepted closing balance once period is approved', () {
      const ts = '2026-11-01T00:00:00Z';
      const p1Approved = LedgerPeriod(
        id: 1,
        name: 'апрель-октябрь 26',
        year: 2026,
        sortOrder: 1,
        openingBalanceCents: 13825,
        actualBalanceCents: 29250,
        isApproved: true,
        lockedClosingCents: 29250,
        approvedAt: ts,
        createdAt: ts,
      );
      const p2 = LedgerPeriod(
        id: 2,
        name: 'ноябрь-декабрь 26',
        year: 2026,
        sortOrder: 2,
        openingBalanceCents: 0,
        actualBalanceCents: 29250,
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      );
      final lockedChain = computePeriodChain([p1Approved, p2], {1: [], 2: []});
      expect(lockedChain[1].period.openingBalanceCents, 29250);
      expect(lockedChain[1].openingIsLocked, isTrue);
      expect(lockedChain[1].isBalanced, isTrue);
    });
  });

  group('Self-Update Manifest', () {
    test('parses version.json and detects newer versionCode', () {
      final remote = RemoteUpdateInfo.fromJson({
        'versionCode': 3,
        'versionName': '1.2.0',
        'apkUrl': 'https://example.com/Ledger-v1.2.0.apk',
        'changelog': 'Тестовое обновление',
      });
      expect(remote.versionCode, 3);
      expect(remote.versionName, '1.2.0');
      expect(remote.changelog, 'Тестовое обновление');

      expect(
        isUpdateAvailable(remote, const AppVersionInfo(versionCode: 2, versionName: '1.1.0')),
        isTrue,
      );
      expect(
        isUpdateAvailable(remote, const AppVersionInfo(versionCode: 3, versionName: '1.2.0')),
        isFalse,
      );
      expect(
        isUpdateAvailable(remote, const AppVersionInfo(versionCode: 4, versionName: '1.3.0')),
        isFalse,
      );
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
    test('generateExcelBytes creates all 5 2026 sheets plus annual summary', () {
      final chain = SeedData2026.buildInMemorySummaries();
      final bytes = generateExcelBytes(chain, annualYear: 2026);
      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys, contains('январь 26'));
      expect(decoded.tables.keys, contains('февраль 26'));
      expect(decoded.tables.keys, contains('март 26'));
      expect(decoded.tables.keys, contains('апрель-октябрь 26'));
      expect(decoded.tables.keys, contains('ноябрь-декабрь 26'));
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

    test('generateTextReport reconciles annual totals with accepted discrepancies', () {
      final chain = SeedData2026.buildInMemorySummaries();
      final text = generateTextReport(chain, annualYear: 2026);
      expect(text, contains('-\$168,25'));
      expect(text, contains('\$2\u00A0143,50'));
      expect(text, contains('ноябрь-декабрь 26'));
    });
  });
}
