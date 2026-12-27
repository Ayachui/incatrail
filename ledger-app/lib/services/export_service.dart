import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../utils/formatters.dart';

String _incomeCommentWithBean(LedgerTransaction tx, int defaultBeanRateCents) {
  final parts = <String>[];
  if (tx.isBeanPurchase) {
    final rate = tx.beanRateCents ?? defaultBeanRateCents;
    parts.add('${formatKgRu(tx.beanKg!)} × ${formatUsd(rate)}/кг');
  }
  if (tx.comment != null && tx.comment!.trim().isNotEmpty) {
    parts.add(tx.comment!.trim());
  }
  return parts.join(' • ');
}

/// Builds a native `.xlsx` workbook mirroring the user's Excel layout.
/// When [annualYear] is provided or multiple periods are passed, also includes
/// a `Год <YYYY>` summary sheet with category totals.
Uint8List generateExcelBytes(
  List<PeriodSummary> periods, {
  int? annualYear,
  int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  final usedNames = <String>{};

  final headerExpenseStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFF5C7AD'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
    verticalAlign: VerticalAlign.Center,
  );
  final headerIncomeStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFC9E7D6'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
    verticalAlign: VerticalAlign.Center,
  );
  final headerReconcileStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFEDE8F5'),
    fontColorHex: ExcelColor.fromHexString('FF3D1B6E'),
    verticalAlign: VerticalAlign.Center,
  );
  final expenseFillStyle = CellStyle(
    backgroundColorHex: ExcelColor.fromHexString('FFFDF1EC'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final incomeFillStyle = CellStyle(
    backgroundColorHex: ExcelColor.fromHexString('FFEAF7F1'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final boldStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final okDiffStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFC9E7D6'),
    fontColorHex: ExcelColor.fromHexString('FF1B5E3F'),
  );
  final warnDiffStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('FFF5C7AD'),
    fontColorHex: ExcelColor.fromHexString('FF8A3412'),
  );
  final usdFormat = NumFormat.custom(formatCode: r'$#,##0.00;-$#,##0.00;$0.00');
  final moneyBoldStyle = CellStyle(
    bold: true,
    numberFormat: usdFormat,
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final moneyStyle = CellStyle(
    numberFormat: usdFormat,
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final moneyExpenseStyle = CellStyle(
    numberFormat: usdFormat,
    backgroundColorHex: ExcelColor.fromHexString('FFFDF1EC'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final moneyIncomeStyle = CellStyle(
    numberFormat: usdFormat,
    backgroundColorHex: ExcelColor.fromHexString('FFEAF7F1'),
    fontColorHex: ExcelColor.fromHexString('FF1A1D21'),
  );
  final moneyOkStyle = CellStyle(
    bold: true,
    numberFormat: usdFormat,
    backgroundColorHex: ExcelColor.fromHexString('FFC9E7D6'),
    fontColorHex: ExcelColor.fromHexString('FF1B5E3F'),
  );
  final moneyWarnStyle = CellStyle(
    bold: true,
    numberFormat: usdFormat,
    backgroundColorHex: ExcelColor.fromHexString('FFF5C7AD'),
    fontColorHex: ExcelColor.fromHexString('FF8A3412'),
  );

  void setCell(Sheet sheet, int col, int row, CellValue value, {CellStyle? style}) {
    final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
    cell.value = value;
    if (style != null) {
      cell.cellStyle = style;
    }
  }

  for (final summary in periods) {
    final sheetName = sanitizeSheetName(summary.period.name, usedNames);
    final sheet = excel[sheetName];

    sheet.setColumnWidth(0, 15);
    sheet.setColumnWidth(1, 30);
    sheet.setColumnWidth(2, 34);
    sheet.setColumnWidth(3, 14);
    sheet.setColumnWidth(4, 3);
    sheet.setColumnWidth(5, 24);
    sheet.setColumnWidth(6, 18);

    var r = 0;
    // Left block: Expenses
    setCell(sheet, 0, r, TextCellValue('Сумма \$'), style: headerExpenseStyle);
    setCell(sheet, 1, r, TextCellValue('Расходы'), style: headerExpenseStyle);
    setCell(sheet, 2, r, TextCellValue('Комментарий'), style: headerExpenseStyle);
    setCell(sheet, 3, r, TextCellValue('Дата'), style: headerExpenseStyle);
    r++;

    for (final tx in summary.expenses) {
      setCell(sheet, 0, r, DoubleCellValue(tx.amountCents / 100), style: moneyExpenseStyle);
      setCell(sheet, 1, r, TextCellValue(tx.categoryName), style: expenseFillStyle);
      setCell(sheet, 2, r, TextCellValue(tx.comment ?? ''), style: expenseFillStyle);
      setCell(sheet, 3, r, TextCellValue(formatDateRu(tx.entryDate)), style: expenseFillStyle);
      r++;
    }
    setCell(sheet, 0, r, DoubleCellValue(summary.totalExpenseCents / 100), style: moneyBoldStyle);
    setCell(sheet, 1, r, TextCellValue('Итого расход'), style: boldStyle);
    r += 2;

    // Left block: Incomes
    setCell(sheet, 0, r, TextCellValue('Сумма \$'), style: headerIncomeStyle);
    setCell(sheet, 1, r, TextCellValue('Приходы'), style: headerIncomeStyle);
    setCell(sheet, 2, r, TextCellValue('Комментарий'), style: headerIncomeStyle);
    setCell(sheet, 3, r, TextCellValue('Дата'), style: headerIncomeStyle);
    r++;

    for (final tx in summary.incomes) {
      setCell(sheet, 0, r, DoubleCellValue(tx.amountCents / 100), style: moneyIncomeStyle);
      setCell(sheet, 1, r, TextCellValue(tx.categoryName), style: incomeFillStyle);
      setCell(
        sheet,
        2,
        r,
        TextCellValue(_incomeCommentWithBean(tx, cacaoBeanCostCents)),
        style: incomeFillStyle,
      );
      setCell(sheet, 3, r, TextCellValue(formatDateRu(tx.entryDate)), style: incomeFillStyle);
      r++;
    }
    setCell(sheet, 0, r, DoubleCellValue(summary.totalIncomeCents / 100), style: moneyBoldStyle);
    setCell(sheet, 1, r, TextCellValue('Итого приход'), style: boldStyle);
    r += 2;

    // Actual unified balance
    setCell(sheet, 1, r, TextCellValue('Фактический остаток'), style: boldStyle);
    if (summary.period.actualBalanceCents != null) {
      setCell(
        sheet,
        0,
        r,
        DoubleCellValue(summary.period.actualBalanceCents! / 100),
        style: moneyBoldStyle,
      );
    } else {
      setCell(sheet, 0, r, TextCellValue('—'), style: boldStyle);
    }
    r += 2;

    // Purple cacao bean cost breakdown table
    final perKgBreakdown = computeCacaoCostBreakdown(cacaoBeanCostCents);
    final batchKg = summary.totalBeanKg;
    final batchCents = summary.totalBeanIncomeCents;
    final batchBreakdown = batchKg > 0 ? computeCacaoCostBreakdown(batchCents) : null;

    setCell(sheet, 0, r, TextCellValue('Себестоимость фиолетовых какао-бобов'), style: headerReconcileStyle);
    setCell(sheet, 1, r, TextCellValue('Доля'), style: headerReconcileStyle);
    setCell(sheet, 2, r, TextCellValue('На 1 кг (\$)'), style: headerReconcileStyle);
    if (batchBreakdown != null) {
      setCell(sheet, 3, r, TextCellValue('Сумма (${formatKgRu(batchKg)}) (\$)'), style: headerReconcileStyle);
    }
    r++;
    for (var i = 0; i < perKgBreakdown.length; i++) {
      final item = perKgBreakdown[i];
      setCell(sheet, 0, r, TextCellValue(item.label), style: item.isMargin ? boldStyle : null);
      setCell(sheet, 1, r, TextCellValue(formatPercentRu(item.percent)), style: item.isMargin ? boldStyle : null);
      setCell(sheet, 2, r, DoubleCellValue(item.amountCents / 100), style: item.isMargin ? moneyBoldStyle : moneyStyle);
      if (batchBreakdown != null) {
        setCell(
          sheet,
          3,
          r,
          DoubleCellValue(batchBreakdown[i].amountCents / 100),
          style: item.isMargin ? moneyBoldStyle : moneyStyle,
        );
      }
      r++;
    }
    setCell(sheet, 0, r, TextCellValue('Итого'), style: boldStyle);
    setCell(sheet, 1, r, TextCellValue('100%'), style: boldStyle);
    setCell(sheet, 2, r, DoubleCellValue(cacaoBeanCostCents / 100), style: moneyBoldStyle);
    if (batchBreakdown != null) {
      setCell(sheet, 3, r, DoubleCellValue(batchCents / 100), style: moneyBoldStyle);
    }

    // Right block: Reconciliation table (Cols F-G)
    setCell(sheet, 5, 0, TextCellValue('Сверка баланса'), style: headerReconcileStyle);
    setCell(sheet, 6, 0, TextCellValue(summary.period.name), style: headerReconcileStyle);

    setCell(sheet, 5, 1, TextCellValue('Прошлый остаток'));
    setCell(sheet, 6, 1, DoubleCellValue(summary.period.openingBalanceCents / 100), style: moneyStyle);

    setCell(sheet, 5, 2, TextCellValue('Приход'));
    setCell(sheet, 6, 2, DoubleCellValue(summary.totalIncomeCents / 100), style: moneyStyle);

    setCell(sheet, 5, 3, TextCellValue('Расход'));
    setCell(sheet, 6, 3, DoubleCellValue(summary.totalExpenseCents / 100), style: moneyStyle);

    setCell(sheet, 5, 4, TextCellValue('Расчётный остаток'), style: boldStyle);
    setCell(
      sheet,
      6,
      4,
      DoubleCellValue(summary.calculatedBalanceCents / 100),
      style: moneyBoldStyle,
    );

    setCell(sheet, 5, 5, TextCellValue('Фактический остаток'));
    if (summary.period.actualBalanceCents != null) {
      setCell(
        sheet,
        6,
        5,
        DoubleCellValue(summary.period.actualBalanceCents! / 100),
        style: moneyStyle,
      );
    } else {
      setCell(sheet, 6, 5, TextCellValue('—'));
    }

    setCell(sheet, 5, 6, TextCellValue('Разница'), style: boldStyle);
    final diff = summary.differenceCents;
    if (diff == null) {
      setCell(sheet, 6, 6, TextCellValue('Не указан факт'));
    } else {
      setCell(
        sheet,
        6,
        6,
        DoubleCellValue(diff / 100),
        style: diff == 0 ? moneyOkStyle : moneyWarnStyle,
      );
    }

    setCell(sheet, 5, 7, TextCellValue('Статус'));
    setCell(
      sheet,
      6,
      7,
      TextCellValue(summary.period.isApproved ? 'Утверждён' : 'В работе'),
      style: summary.period.isApproved ? okDiffStyle : warnDiffStyle,
    );
  }

  // Annual summary sheet
  if (annualYear != null || periods.length > 1) {
    final yearLabel = annualYear ?? (periods.isNotEmpty ? periods.last.period.year : DateTime.now().year);
    final sheetName = sanitizeSheetName('Год $yearLabel', usedNames);
    final sheet = excel[sheetName];

    sheet.setColumnWidth(0, 26);
    sheet.setColumnWidth(1, 16);
    sheet.setColumnWidth(2, 16);
    sheet.setColumnWidth(3, 16);
    sheet.setColumnWidth(4, 16);
    sheet.setColumnWidth(5, 16);
    sheet.setColumnWidth(6, 16);
    sheet.setColumnWidth(7, 15);

    final headers = [
      'Период',
      'Прошлый',
      'Приход',
      'Расход',
      'Расчётный',
      'Факт',
      'Разница',
      'Статус',
    ];
    for (var c = 0; c < headers.length; c++) {
      setCell(sheet, c, 0, TextCellValue(headers[c]), style: headerReconcileStyle);
    }

    var row = 1;
    var sumIncome = 0;
    var sumExpense = 0;
    var sumDiscrepancy = 0;
    for (final s in periods) {
      sumIncome += s.totalIncomeCents;
      sumExpense += s.totalExpenseCents;
      sumDiscrepancy += s.differenceCents ?? 0;

      setCell(sheet, 0, row, TextCellValue(s.period.name));
      setCell(sheet, 1, row, DoubleCellValue(s.period.openingBalanceCents / 100), style: moneyStyle);
      setCell(sheet, 2, row, DoubleCellValue(s.totalIncomeCents / 100), style: moneyStyle);
      setCell(sheet, 3, row, DoubleCellValue(s.totalExpenseCents / 100), style: moneyStyle);
      setCell(sheet, 4, row, DoubleCellValue(s.calculatedBalanceCents / 100), style: moneyBoldStyle);
      if (s.period.actualBalanceCents != null) {
        setCell(sheet, 5, row, DoubleCellValue(s.period.actualBalanceCents! / 100), style: moneyStyle);
      } else {
        setCell(sheet, 5, row, TextCellValue('—'));
      }
      final diff = s.differenceCents;
      if (diff != null) {
        setCell(
          sheet,
          6,
          row,
          DoubleCellValue(diff / 100),
          style: diff == 0 ? moneyOkStyle : moneyWarnStyle,
        );
      } else {
        setCell(sheet, 6, row, TextCellValue('—'));
      }
      setCell(
        sheet,
        7,
        row,
        TextCellValue(s.period.isApproved ? 'Утверждён' : 'В работе'),
      );
      row++;
    }

    final firstOpening = periods.isNotEmpty ? periods.first.period.openingBalanceCents : 0;
    final lastClosing = periods.isNotEmpty ? periods.last.closingForChainCents : 0;
    setCell(sheet, 0, row, TextCellValue('ИТОГО'), style: boldStyle);
    setCell(sheet, 1, row, DoubleCellValue(firstOpening / 100), style: moneyBoldStyle);
    setCell(sheet, 2, row, DoubleCellValue(sumIncome / 100), style: moneyBoldStyle);
    setCell(sheet, 3, row, DoubleCellValue(sumExpense / 100), style: moneyBoldStyle);
    setCell(sheet, 4, row, DoubleCellValue(lastClosing / 100), style: moneyBoldStyle);
    setCell(sheet, 5, row, DoubleCellValue(lastClosing / 100), style: moneyBoldStyle);
    setCell(
      sheet,
      6,
      row,
      DoubleCellValue(sumDiscrepancy / 100),
      style: sumDiscrepancy == 0 ? moneyOkStyle : moneyWarnStyle,
    );
    row += 2;

    // Category breakdowns
    final expByCat = <String, int>{};
    final incByCat = <String, int>{};
    for (final s in periods) {
      for (final tx in s.expenses) {
        expByCat[tx.categoryName] = (expByCat[tx.categoryName] ?? 0) + tx.amountCents;
      }
      for (final tx in s.incomes) {
        incByCat[tx.categoryName] = (incByCat[tx.categoryName] ?? 0) + tx.amountCents;
      }
    }
    final expEntries = expByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final incEntries = incByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    setCell(sheet, 0, row, TextCellValue('Расходы по категориям'), style: headerExpenseStyle);
    setCell(sheet, 1, row, TextCellValue('Сумма \$'), style: headerExpenseStyle);
    row++;
    for (final e in expEntries) {
      setCell(sheet, 0, row, TextCellValue(e.key), style: expenseFillStyle);
      setCell(sheet, 1, row, DoubleCellValue(e.value / 100), style: moneyExpenseStyle);
      row++;
    }
    setCell(sheet, 0, row, TextCellValue('Итого расходы'), style: boldStyle);
    setCell(sheet, 1, row, DoubleCellValue(sumExpense / 100), style: moneyBoldStyle);
    row += 2;

    setCell(sheet, 0, row, TextCellValue('Приходы по категориям'), style: headerIncomeStyle);
    setCell(sheet, 1, row, TextCellValue('Сумма \$'), style: headerIncomeStyle);
    row++;
    for (final e in incEntries) {
      setCell(sheet, 0, row, TextCellValue(e.key), style: incomeFillStyle);
      setCell(sheet, 1, row, DoubleCellValue(e.value / 100), style: moneyIncomeStyle);
      row++;
    }
    setCell(sheet, 0, row, TextCellValue('Итого приходы'), style: boldStyle);
    setCell(sheet, 1, row, DoubleCellValue(sumIncome / 100), style: moneyBoldStyle);
    row += 2;

    // Annual purple cacao bean cost breakdown table
    final perKgBreakdown = computeCacaoCostBreakdown(cacaoBeanCostCents);
    final annualBeanKg = periods.fold<double>(0.0, (a, s) => a + s.totalBeanKg);
    final annualBeanCents = periods.fold<int>(0, (a, s) => a + s.totalBeanIncomeCents);
    final annualBeanBreakdown =
        annualBeanKg > 0 ? computeCacaoCostBreakdown(annualBeanCents) : null;

    setCell(sheet, 0, row, TextCellValue('Себестоимость фиолетовых какао-бобов'), style: headerReconcileStyle);
    setCell(sheet, 1, row, TextCellValue('Доля'), style: headerReconcileStyle);
    setCell(sheet, 2, row, TextCellValue('На 1 кг (\$)'), style: headerReconcileStyle);
    if (annualBeanBreakdown != null) {
      setCell(sheet, 3, row, TextCellValue('Сумма (${formatKgRu(annualBeanKg)}) (\$)'), style: headerReconcileStyle);
    }
    row++;
    for (var i = 0; i < perKgBreakdown.length; i++) {
      final item = perKgBreakdown[i];
      setCell(sheet, 0, row, TextCellValue(item.label), style: item.isMargin ? boldStyle : null);
      setCell(sheet, 1, row, TextCellValue(formatPercentRu(item.percent)), style: item.isMargin ? boldStyle : null);
      setCell(sheet, 2, row, DoubleCellValue(item.amountCents / 100), style: item.isMargin ? moneyBoldStyle : moneyStyle);
      if (annualBeanBreakdown != null) {
        setCell(
          sheet,
          3,
          row,
          DoubleCellValue(annualBeanBreakdown[i].amountCents / 100),
          style: item.isMargin ? moneyBoldStyle : moneyStyle,
        );
      }
      row++;
    }
    setCell(sheet, 0, row, TextCellValue('Итого'), style: boldStyle);
    setCell(sheet, 1, row, TextCellValue('100%'), style: boldStyle);
    setCell(sheet, 2, row, DoubleCellValue(cacaoBeanCostCents / 100), style: moneyBoldStyle);
    if (annualBeanBreakdown != null) {
      setCell(sheet, 3, row, DoubleCellValue(annualBeanCents / 100), style: moneyBoldStyle);
    }
  }

  // Delete the empty default sheet if we created our own named sheets
  if (!usedNames.contains(defaultSheet.toLowerCase()) && excel.tables.length > 1) {
    excel.delete(defaultSheet);
  }

  final encoded = excel.encode();
  if (encoded == null) {
    throw StateError('Не удалось сформировать Excel-файл');
  }
  return Uint8List.fromList(encoded);
}

/// Generates a branded Russian PDF report using bundled DejaVuSans Cyrillic fonts.
Future<Uint8List> generatePdfBytes(
  List<PeriodSummary> periods, {
  required Uint8List fontRegular,
  required Uint8List fontBold,
  Uint8List? logoBytes,
  bool includePhotos = true,
  int? annualYear,
  int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
}) async {
  final regular = pw.Font.ttf(ByteData.sublistView(fontRegular));
  final bold = pw.Font.ttf(ByteData.sublistView(fontBold));

  final pdf = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  final brandPurple = PdfColor.fromInt(0xFF3D1B6E);
  final brandSoft = PdfColor.fromInt(0xFFF2ECF9);
  final expenseColor = PdfColor.fromInt(0xFFC85A32);
  final expenseBg = PdfColor.fromInt(0xFFFDF1EC);
  final incomeColor = PdfColor.fromInt(0xFF237A57);
  final incomeBg = PdfColor.fromInt(0xFFEAF7F1);
  final warnColor = PdfColor.fromInt(0xFFB45309);
  final warnBg = PdfColor.fromInt(0xFFFEF3C7);
  final borderColor = PdfColor.fromInt(0xFFE2DDD3);
  final textColor = PdfColor.fromInt(0xFF1A1D21);
  final mutedColor = PdfColor.fromInt(0xFF666B73);

  final logoImage = logoBytes != null ? pw.MemoryImage(logoBytes) : null;
  final titleLabel = annualYear != null
      ? 'Годовой отчёт — $annualYear'
      : (periods.length == 1 ? periods.first.period.name : 'Сводный отчёт');

  pw.Widget buildCacaoCostTable({required double totalKg, required int totalCents}) {
    final perKg = computeCacaoCostBreakdown(cacaoBeanCostCents);
    final batch = totalKg > 0 ? computeCacaoCostBreakdown(totalCents) : null;
    final headers = [
      'Статья',
      'Доля',
      'На 1 кг',
      if (batch != null) 'За ${formatKgRu(totalKg)}',
    ];
    final rows = <List<String>>[
      for (var i = 0; i < perKg.length; i++)
        [
          perKg[i].label,
          formatPercentRu(perKg[i].percent),
          formatUsd(perKg[i].amountCents),
          if (batch != null) formatUsd(batch[i].amountCents),
        ],
      [
        'Итого',
        '100%',
        formatUsd(cacaoBeanCostCents),
        if (batch != null) formatUsd(totalCents),
      ],
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 14),
        pw.Text(
          'Себестоимость фиолетовых какао-бобов (${formatUsd(cacaoBeanCostCents)}/кг)',
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: brandPurple),
        ),
        pw.SizedBox(height: 5),
        pw.TableHelper.fromTextArray(
          headers: headers,
          headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: brandPurple),
          headerDecoration: pw.BoxDecoration(color: brandSoft),
          cellStyle: pw.TextStyle(fontSize: 8.5, color: textColor),
          border: pw.TableBorder.all(color: borderColor, width: 0.6),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            if (batch != null) 3: pw.Alignment.centerRight,
          },
          data: rows,
        ),
      ],
    );
  }

  pw.Widget buildHeader(String subtitle) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      margin: const pw.EdgeInsets.only(bottom: 14),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: brandPurple, width: 1.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            children: [
              if (logoImage != null)
                pw.Container(
                  margin: const pw.EdgeInsets.only(right: 10),
                  width: 52,
                  height: 30,
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Ledger',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: brandPurple,
                    ),
                  ),
                  pw.Text(
                    subtitle,
                    style: pw.TextStyle(fontSize: 10, color: mutedColor),
                  ),
                ],
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Сформировано',
                style: pw.TextStyle(fontSize: 8, color: mutedColor),
              ),
              pw.Text(
                formatDateTimeRu(DateTime.now()),
                style: pw.TextStyle(fontSize: 9, color: textColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Annual overview page if annual export
  if (annualYear != null || periods.length > 1) {
    final sumIncome = periods.fold<int>(0, (a, s) => a + s.totalIncomeCents);
    final sumExpense = periods.fold<int>(0, (a, s) => a + s.totalExpenseCents);
    final sumDiscrepancy = periods.fold<int>(0, (a, s) => a + (s.differenceCents ?? 0));
    final firstOpening = periods.isNotEmpty ? periods.first.period.openingBalanceCents : 0;
    final lastClosing = periods.isNotEmpty ? periods.last.closingForChainCents : 0;

    final expByCat = <String, int>{};
    for (final s in periods) {
      for (final tx in s.expenses) {
        expByCat[tx.categoryName] = (expByCat[tx.categoryName] ?? 0) + tx.amountCents;
      }
    }
    final topExp = expByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          buildHeader(titleLabel),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: brandSoft,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderColor),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _pdfStat('Входной остаток', formatUsd(firstOpening), textColor),
                _pdfStat('Приход всего', formatUsd(sumIncome, showPlus: true), incomeColor),
                _pdfStat('Расход всего', formatUsd(sumExpense), expenseColor),
                if (sumDiscrepancy != 0)
                  _pdfStat('Расхождения', formatUsd(sumDiscrepancy, showPlus: true), warnColor),
                _pdfStat('Итоговый остаток', formatUsd(lastClosing), brandPurple),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Сводка по периодам',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: textColor),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Период', 'Прошлый', 'Приход', 'Расход', 'Расчётный', 'Факт', 'Разница'],
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: brandPurple),
            headerDecoration: pw.BoxDecoration(color: brandSoft),
            cellStyle: pw.TextStyle(fontSize: 8.5, color: textColor),
            border: pw.TableBorder.all(color: borderColor, width: 0.6),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerRight,
            },
            data: periods.map((s) {
              return [
                '${s.period.name}${s.period.isApproved ? ' ✓' : ''}',
                formatUsd(s.period.openingBalanceCents),
                formatUsd(s.totalIncomeCents),
                formatUsd(s.totalExpenseCents),
                formatUsd(s.calculatedBalanceCents),
                s.period.actualBalanceCents == null ? '—' : formatUsd(s.period.actualBalanceCents!),
                s.differenceCents == null ? '—' : formatUsd(s.differenceCents!),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Расходы по категориям',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: textColor),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Категория', 'Сумма (USD)'],
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: expenseColor),
            headerDecoration: pw.BoxDecoration(color: expenseBg),
            cellStyle: pw.TextStyle(fontSize: 9, color: textColor),
            border: pw.TableBorder.all(color: borderColor, width: 0.6),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
            },
            data: topExp.map((e) => [e.key, formatUsd(e.value)]).toList(),
          ),
          buildCacaoCostTable(
            totalKg: periods.fold<double>(0.0, (a, s) => a + s.totalBeanKg),
            totalCents: periods.fold<int>(0, (a, s) => a + s.totalBeanIncomeCents),
          ),
        ],
      ),
    );
  }

  // Individual period pages
  for (final summary in periods) {
    final diff = summary.differenceCents;
    final badgeBg = diff == null ? brandSoft : (diff == 0 ? incomeBg : warnBg);
    final badgeText = diff == null ? brandPurple : (diff == 0 ? incomeColor : warnColor);
    final badgeLabel = diff == null
        ? 'Факт не указан'
        : (diff == 0 ? 'Сходится ✓' : 'Расхождение: ${formatUsd(diff)}');

    final photosToAttach = <({LedgerTransaction tx, pw.MemoryImage img})>[];
    if (includePhotos) {
      for (final tx in summary.transactions) {
        final path = tx.photoPath;
        if (path == null || path.isEmpty) continue;
        try {
          final file = File(path);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            if (bytes.isNotEmpty) {
              photosToAttach.add((tx: tx, img: pw.MemoryImage(bytes)));
            }
          }
        } catch (_) {
          // Skip unreadable photo file
        }
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          buildHeader('Ведомость: ${summary.period.name}${summary.period.isApproved ? ' • Утверждён' : ' • В работе'}'),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFFAF9F6),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: borderColor),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Сверка баланса',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: textColor),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: pw.BoxDecoration(
                        color: badgeBg,
                        borderRadius: pw.BorderRadius.circular(10),
                      ),
                      child: pw.Text(
                        badgeLabel,
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: badgeText),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _pdfStat('Прошлый остаток', formatUsd(summary.period.openingBalanceCents), textColor),
                    _pdfStat('Приход', formatUsd(summary.totalIncomeCents, showPlus: true), incomeColor),
                    _pdfStat('Расход', formatUsd(summary.totalExpenseCents), expenseColor),
                    _pdfStat('Расчётный', formatUsd(summary.calculatedBalanceCents), brandPurple),
                    _pdfStat(
                      'Факт',
                      summary.period.actualBalanceCents == null
                          ? '—'
                          : formatUsd(summary.period.actualBalanceCents!),
                      textColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Расходы',
                style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: expenseColor),
              ),
              pw.Text(
                formatUsd(summary.totalExpenseCents),
                style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: expenseColor),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          if (summary.expenses.isEmpty)
            pw.Text('Нет расходов', style: pw.TextStyle(fontSize: 9, color: mutedColor))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Категория', 'Комментарий', 'Дата', 'Сумма'],
              headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: textColor),
              headerDecoration: pw.BoxDecoration(color: expenseBg),
              cellStyle: pw.TextStyle(fontSize: 8.5, color: textColor),
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.4),
                1: const pw.FlexColumnWidth(2.6),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.3),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.centerRight,
              },
              data: summary.expenses
                  .map((tx) => [
                        tx.categoryName,
                        tx.comment ?? '',
                        formatDateRu(tx.entryDate),
                        formatUsd(tx.amountCents),
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 16),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Приходы',
                style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: incomeColor),
              ),
              pw.Text(
                formatUsd(summary.totalIncomeCents, showPlus: true),
                style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: incomeColor),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          if (summary.incomes.isEmpty)
            pw.Text('Нет приходов', style: pw.TextStyle(fontSize: 9, color: mutedColor))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Категория', 'Комментарий', 'Дата', 'Сумма'],
              headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: textColor),
              headerDecoration: pw.BoxDecoration(color: incomeBg),
              cellStyle: pw.TextStyle(fontSize: 8.5, color: textColor),
              border: pw.TableBorder.all(color: borderColor, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.4),
                1: const pw.FlexColumnWidth(2.6),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.3),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.center,
                3: pw.Alignment.centerRight,
              },
              data: summary.incomes
                  .map((tx) => [
                        tx.categoryName,
                        _incomeCommentWithBean(tx, cacaoBeanCostCents),
                        formatDateRu(tx.entryDate),
                        formatUsd(tx.amountCents, showPlus: true),
                      ])
                  .toList(),
            ),
          buildCacaoCostTable(
            totalKg: summary.totalBeanKg,
            totalCents: summary.totalBeanIncomeCents,
          ),
          if (photosToAttach.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Приложенные фото чеков (${photosToAttach.length})',
              style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: brandPurple),
            ),
            pw.SizedBox(height: 8),
            pw.Wrap(
              spacing: 12,
              runSpacing: 12,
              children: photosToAttach.map((entry) {
                return pw.Container(
                  width: 260,
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderColor),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        height: 180,
                        width: double.infinity,
                        alignment: pw.Alignment.center,
                        child: pw.Image(entry.img, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        '${entry.tx.categoryName} — ${formatUsd(entry.tx.amountCents)}',
                        style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: textColor),
                      ),
                      if (entry.tx.comment != null && entry.tx.comment!.isNotEmpty)
                        pw.Text(
                          entry.tx.comment!,
                          style: pw.TextStyle(fontSize: 8, color: mutedColor),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  return pdf.save();
}

pw.Widget _pdfStat(String label, String value, PdfColor color) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: pw.TextStyle(fontSize: 7.5, color: PdfColor.fromInt(0xFF666B73))),
      pw.SizedBox(height: 2),
      pw.Text(
        value,
        style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: color),
      ),
    ],
  );
}

void _appendCacaoCostText(
  StringBuffer buf, {
  required int cacaoBeanCostCents,
  required double totalKg,
  required int totalCents,
}) {
  final perKg = computeCacaoCostBreakdown(cacaoBeanCostCents);
  final batch = totalKg > 0 ? computeCacaoCostBreakdown(totalCents) : null;
  buf.writeln('');
  buf.writeln('Себестоимость фиолетовых какао-бобов (${formatUsd(cacaoBeanCostCents)}/кг):');
  for (var i = 0; i < perKg.length; i++) {
    final item = perKg[i];
    final batchStr = batch != null ? ' | партия: ${formatUsd(batch[i].amountCents)}' : '';
    buf.writeln('• ${item.label} — ${formatPercentRu(item.percent)} (${formatUsd(item.amountCents)}/кг$batchStr)');
  }
  if (batch != null) {
    buf.writeln('Итого сухих бобов: ${formatKgRu(totalKg)} — ${formatUsd(totalCents)}');
  }
}

/// Generates a compact, readable Russian text summary for WhatsApp / Telegram.
String generateTextReport(
  List<PeriodSummary> periods, {
  int? annualYear,
  int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
}) {
  final buf = StringBuffer();
  if (annualYear != null || periods.length > 1) {
    final year = annualYear ?? (periods.isNotEmpty ? periods.last.period.year : DateTime.now().year);
    final sumIncome = periods.fold<int>(0, (a, s) => a + s.totalIncomeCents);
    final sumExpense = periods.fold<int>(0, (a, s) => a + s.totalExpenseCents);
    final sumDiscrepancy = periods.fold<int>(0, (a, s) => a + (s.differenceCents ?? 0));
    final firstOpen = periods.isNotEmpty ? periods.first.period.openingBalanceCents : 0;
    final lastClose = periods.isNotEmpty ? periods.last.closingForChainCents : 0;

    buf.writeln('📊 Ledger — Отчёт за $year год');
    buf.writeln('Входной остаток: ${formatUsd(firstOpen)}');
    buf.writeln('Приход всего: ${formatUsd(sumIncome, showPlus: true)}');
    buf.writeln('Расход всего: ${formatUsd(sumExpense)}');
    if (sumDiscrepancy != 0) {
      buf.writeln('Принятые расхождения: ${formatUsd(sumDiscrepancy, showPlus: true)}');
    }
    buf.writeln('Итоговый остаток: ${formatUsd(lastClose)}');
    buf.writeln('');
    for (final s in periods) {
      final diffStr = s.differenceCents == null
          ? 'факт не указан'
          : (s.differenceCents == 0 ? 'сходится ✓' : 'принята разница ${formatUsd(s.differenceCents!)}');
      buf.writeln('• ${s.period.name}: +${formatUsd(s.totalIncomeCents)} / -${formatUsd(s.totalExpenseCents)} → ${formatUsd(s.closingForChainCents)} ($diffStr)');
    }
    _appendCacaoCostText(
      buf,
      cacaoBeanCostCents: cacaoBeanCostCents,
      totalKg: periods.fold<double>(0.0, (a, s) => a + s.totalBeanKg),
      totalCents: periods.fold<int>(0, (a, s) => a + s.totalBeanIncomeCents),
    );
    return buf.toString().trim();
  }

  if (periods.isEmpty) return 'Ledger — Нет данных';
  final s = periods.first;
  buf.writeln('📊 Ledger — ${s.period.name}${s.period.isApproved ? ' (утверждён)' : ''}');
  buf.writeln('Прошлый остаток: ${formatUsd(s.period.openingBalanceCents)}');
  buf.writeln('Приход: ${formatUsd(s.totalIncomeCents, showPlus: true)}');
  buf.writeln('Расход: ${formatUsd(s.totalExpenseCents)}');
  buf.writeln('Расчётный остаток: ${formatUsd(s.calculatedBalanceCents)}');
  if (s.period.actualBalanceCents != null) {
    buf.writeln('Фактический остаток: ${formatUsd(s.period.actualBalanceCents!)}');
    final diff = s.differenceCents!;
    if (diff == 0) {
      buf.writeln('Сверка: сходится ✓');
    } else {
      buf.writeln('Разница: ${formatUsd(diff)}');
    }
  }

  if (s.expenses.isNotEmpty) {
    buf.writeln('');
    buf.writeln('Расходы (${formatUsd(s.totalExpenseCents)}):');
    for (final tx in s.expenses) {
      final extra = (tx.comment != null && tx.comment!.isNotEmpty) ? ' — ${tx.comment}' : '';
      buf.writeln('• ${tx.categoryName}: ${formatUsd(tx.amountCents)}$extra');
    }
  }

  if (s.incomes.isNotEmpty) {
    buf.writeln('');
    buf.writeln('Приходы (${formatUsd(s.totalIncomeCents, showPlus: true)}):');
    for (final tx in s.incomes) {
      final commentText = _incomeCommentWithBean(tx, cacaoBeanCostCents);
      final extra = commentText.isNotEmpty ? ' — $commentText' : '';
      buf.writeln('• ${tx.categoryName}: ${formatUsd(tx.amountCents, showPlus: true)}$extra');
    }
  }

  _appendCacaoCostText(
    buf,
    cacaoBeanCostCents: cacaoBeanCostCents,
    totalKg: s.totalBeanKg,
    totalCents: s.totalBeanIncomeCents,
  );

  return buf.toString().trim();
}

class ExportService {
  static Future<File> _writeTempFile(String fileName, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> shareExcel(
    List<PeriodSummary> periods, {
    int? annualYear,
    int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
  }) async {
    final bytes = generateExcelBytes(
      periods,
      annualYear: annualYear,
      cacaoBeanCostCents: cacaoBeanCostCents,
    );
    final label = annualYear != null
        ? 'God_$annualYear'
        : sanitizeFileName(periods.length == 1 ? periods.first.period.name : 'Report');
    final file = await _writeTempFile('Ledger_$label.xlsx', bytes);
    await Share.shareXFiles(
      [
        XFile(
          file.path,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      ],
      subject: annualYear != null
          ? 'Ledger — отчёт за $annualYear год'
          : 'Ledger — ${periods.first.period.name}',
    );
  }

  static Future<void> sharePdf(
    List<PeriodSummary> periods, {
    bool includePhotos = true,
    int? annualYear,
    int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
  }) async {
    final regularData = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
    final boldData = await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf');
    Uint8List? logoBytes;
    try {
      final logoData = await rootBundle.load('assets/images/inca_mark.png');
      logoBytes = logoData.buffer.asUint8List();
    } catch (_) {
      logoBytes = null;
    }

    final bytes = await generatePdfBytes(
      periods,
      fontRegular: regularData.buffer.asUint8List(),
      fontBold: boldData.buffer.asUint8List(),
      logoBytes: logoBytes,
      includePhotos: includePhotos,
      annualYear: annualYear,
      cacaoBeanCostCents: cacaoBeanCostCents,
    );

    final label = annualYear != null
        ? 'God_$annualYear'
        : sanitizeFileName(periods.length == 1 ? periods.first.period.name : 'Report');
    final file = await _writeTempFile('Ledger_$label.pdf', bytes);
    await Share.shareXFiles(
      [
        XFile(file.path, mimeType: 'application/pdf'),
      ],
      subject: annualYear != null
          ? 'Ledger — отчёт за $annualYear год'
          : 'Ledger — ${periods.first.period.name}',
    );
  }

  static Future<void> shareText(
    List<PeriodSummary> periods, {
    int? annualYear,
    int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
  }) async {
    final text = generateTextReport(
      periods,
      annualYear: annualYear,
      cacaoBeanCostCents: cacaoBeanCostCents,
    );
    await Share.share(text);
  }

  static Future<void> shareJsonBackup(String jsonString) async {
    final date = toIsoDate(DateTime.now());
    final file = await _writeTempFile('Ledger_backup_$date.json', utf8.encode(jsonString));
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Ledger — резервная копия ($date)',
    );
  }
}
