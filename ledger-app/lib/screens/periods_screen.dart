import 'package:material_ui/material_ui.dart';

import '../models/ledger_models.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PeriodsScreen extends StatefulWidget {
  const PeriodsScreen({
    super.key,
    required this.controller,
    required this.onOpenPeriod,
  });

  final LedgerController controller;
  final VoidCallback onOpenPeriod;

  @override
  State<PeriodsScreen> createState() => _PeriodsScreenState();
}

class _PeriodsScreenState extends State<PeriodsScreen> {
  int? _selectedYear;
  bool _showBreakdown = false;

  Future<void> _showCreatePeriodDialog() async {
    final summaries = widget.controller.summaries;
    final latest = summaries.isNotEmpty ? summaries.last : null;
    final suggestion = suggestNextPeriod(latest?.period.name, latest?.period.year);

    final nameCtrl = TextEditingController(text: suggestion.name);
    final yearCtrl = TextEditingController(text: suggestion.year.toString());
    final openingCtrl = TextEditingController(text: '0');

    var approvePrev = latest != null && !latest.period.isApproved;
    var applyRecurring = widget.controller.recurringExpenses.any((r) => r.isActive);
    var recMult = 1;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Новый период'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Название периода',
                    hintText: 'Например: ноябрь 26',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: yearCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Год'),
                ),
                const SizedBox(height: 12),
                if (latest != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.brandBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Начальный остаток из «${latest.period.name}»:',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatUsd(latest.closingForChainCents),
                          style: tabularStyle(
                            const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brand,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'С учётом принятого расхождения, если указан фактический остаток.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  TextField(
                    controller: openingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Начальный остаток (USD)',
                      prefixText: '\$ ',
                    ),
                  ),
                if (latest != null && !latest.period.isApproved) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.brand,
                    value: approvePrev,
                    onChanged: (v) => setDialogState(() => approvePrev = v ?? false),
                    title: Text(
                      'Утвердить «${latest.period.name}»',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Зафиксирует переносимый остаток от изменений',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
                if (widget.controller.recurringExpenses.any((r) => r.isActive)) ...[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.brand,
                    value: applyRecurring,
                    onChanged: (v) => setDialogState(() => applyRecurring = v ?? false),
                    title: const Text(
                      'Добавить постоянные расходы',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (applyRecurring)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text('Месяцев: ', style: TextStyle(fontSize: 13)),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          onPressed: recMult > 1 ? () => setDialogState(() => recMult--) : null,
                        ),
                        Text('×$recMult', style: const TextStyle(fontWeight: FontWeight.w700)),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          onPressed: recMult < 12 ? () => setDialogState(() => recMult++) : null,
                        ),
                      ],
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );

    if (created == true) {
      final parsedYear = int.tryParse(yearCtrl.text.trim()) ?? suggestion.year;
      final emptyOpening = latest == null
          ? (parseUsdToCents(openingCtrl.text, allowNegative: true) ?? 0)
          : null;
      await widget.controller.createPeriod(
        name: nameCtrl.text.trim(),
        year: parsedYear,
        initialOpeningForEmptyCents: emptyOpening,
        approvePrevious: approvePrev,
        applyRecurring: applyRecurring,
        recurringMultiplier: recMult,
      );
      widget.onOpenPeriod();
    }

    nameCtrl.dispose();
    yearCtrl.dispose();
    openingCtrl.dispose();
  }

  Future<void> _renamePeriod(LedgerPeriod period) async {
    final nameCtrl = TextEditingController(text: period.name);
    final yearCtrl = TextEditingController(text: period.year.toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Переименовать период'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Название'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: yearCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Год'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) Navigator.of(ctx).pop(true);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final y = int.tryParse(yearCtrl.text.trim()) ?? period.year;
      await widget.controller.renamePeriod(period.id, nameCtrl.text.trim(), y);
    }
    nameCtrl.dispose();
    yearCtrl.dispose();
  }

  Future<void> _confirmDeletePeriod(PeriodSummary summary) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Удалить «${summary.period.name}»?'),
        content: const Text(
          'Все записи и прикреплённые фото этого периода будут удалены. Переносимые остатки следующих периодов пересчитаются.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.deletePeriod(summary.period.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final years = widget.controller.availableYears;
    final activeYear = (_selectedYear != null && years.contains(_selectedYear))
        ? _selectedYear!
        : years.first;
    final yearSummaries = widget.controller.summariesForYear(activeYear);

    final sumIncome = yearSummaries.fold<int>(0, (a, s) => a + s.totalIncomeCents);
    final sumExpense = yearSummaries.fold<int>(0, (a, s) => a + s.totalExpenseCents);
    final sumDiscrepancy = yearSummaries.fold<int>(0, (a, s) => a + (s.differenceCents ?? 0));
    final firstOpen = yearSummaries.isNotEmpty ? yearSummaries.first.period.openingBalanceCents : 0;
    final lastClosing = yearSummaries.isNotEmpty ? yearSummaries.last.closingForChainCents : 0;

    final expByCat = <String, int>{};
    for (final s in yearSummaries) {
      for (final tx in s.expenses) {
        expByCat[tx.categoryName] = (expByCat[tx.categoryName] ?? 0) + tx.amountCents;
      }
    }
    final topExp = expByCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final allReversed = widget.controller.summaries.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Периоды',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (years.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: activeYear,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand,
                  ),
                  items: years
                      .map((y) => DropdownMenuItem(value: y, child: Text('$y год')))
                      .toList(),
                  onChanged: (y) => setState(() => _selectedYear = y),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          // Annual Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'СВОДКА • ГОД $activeYear',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.brand,
                        ),
                      ),
                      Text(
                        '${yearSummaries.length} пер.',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _YearMetric(
                          label: 'Приход',
                          value: formatUsd(sumIncome, showPlus: true),
                          color: AppColors.income,
                        ),
                      ),
                      Expanded(
                        child: _YearMetric(
                          label: 'Расход',
                          value: formatUsd(sumExpense),
                          color: AppColors.expense,
                        ),
                      ),
                      Expanded(
                        child: _YearMetric(
                          label: 'Итог. остаток',
                          value: formatUsd(lastClosing),
                          color: AppColors.brand,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Входной остаток года: ${formatUsd(firstOpen)}',
                    style: tabularStyle(
                      const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                  if (sumDiscrepancy != 0) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Принятые расхождения за год: ${formatUsd(sumDiscrepancy, showPlus: true)}',
                      style: tabularStyle(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                  if (topExp.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => setState(() => _showBreakdown = !_showBreakdown),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              _showBreakdown
                                  ? 'Скрыть расходы по категориям'
                                  : 'Расходы по категориям (${topExp.length})',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brand,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _showBreakdown
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 18,
                              color: AppColors.brand,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showBreakdown) ...[
                      const Divider(),
                      const SizedBox(height: 6),
                      ...topExp.map((e) {
                        final share = sumExpense > 0 ? e.value / sumExpense : 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.key,
                                      style: const TextStyle(fontSize: 13.5),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatUsd(e.value),
                                    style: tabularStyle(
                                      const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.expense,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: share,
                                  minHeight: 4,
                                  backgroundColor: AppColors.expenseSoft,
                                  color: AppColors.expense.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'ВСЕ ПЕРИОДЫ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),

          ...allReversed.map((s) {
            final isSelected = widget.controller.selectedPeriodId == s.period.id;
            final diff = s.differenceCents;
            final Color statusColor;
            final String statusLabel;
            if (diff == null) {
              statusColor = AppColors.textMuted;
              statusLabel = 'Факт не указан';
            } else if (diff == 0) {
              statusColor = AppColors.income;
              statusLabel = 'Сходится ✓';
            } else {
              statusColor = AppColors.warning;
              statusLabel = 'Разница ${formatUsd(diff)}';
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isSelected ? AppColors.brand : AppColors.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    widget.controller.selectPeriod(s.period.id);
                    widget.onOpenPeriod();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      s.period.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (s.period.isApproved) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.incomeSoft,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Утверждён',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.income,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                              onSelected: (action) {
                                if (action == 'rename') {
                                  _renamePeriod(s.period);
                                } else if (action == 'approve') {
                                  widget.controller.approvePeriod(s.period.id);
                                } else if (action == 'unapprove') {
                                  widget.controller.unapprovePeriod(s.period.id);
                                } else if (action == 'delete') {
                                  _confirmDeletePeriod(s);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Переименовать'),
                                ),
                                if (!s.period.isApproved)
                                  const PopupMenuItem(
                                    value: 'approve',
                                    child: Text('Утвердить и зафиксировать'),
                                  )
                                else
                                  const PopupMenuItem(
                                    value: 'unapprove',
                                    child: Text('Снять утверждение'),
                                  ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Удалить период',
                                    style: TextStyle(color: AppColors.expense),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.hasDiscrepancy
                                    ? '${formatUsd(s.period.openingBalanceCents)}  →  ${formatUsd(s.acceptedClosingCents)} (принят; расч. ${formatUsd(s.calculatedBalanceCents)})'
                                    : '${formatUsd(s.period.openingBalanceCents)}  →  ${formatUsd(s.closingForChainCents)}',
                                style: tabularStyle(
                                  const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brand,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'Приход ${formatUsd(s.totalIncomeCents, showPlus: true)}',
                                    style: tabularStyle(
                                      const TextStyle(fontSize: 12.5, color: AppColors.income),
                                    ),
                                  ),
                                  Text(
                                    'Расход ${formatUsd(s.totalExpenseCents)}',
                                    style: tabularStyle(
                                      const TextStyle(fontSize: 12.5, color: AppColors.expense),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: diff == null
                                      ? AppColors.surfaceAlt
                                      : (diff == 0 ? AppColors.incomeSoft : AppColors.warningSoft),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: tabularStyle(
                                    TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        onPressed: _showCreatePeriodDialog,
        icon: const Icon(Icons.add),
        label: const Text(
          'Новый период',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _YearMetric extends StatelessWidget {
  const _YearMetric({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: tabularStyle(
            TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
