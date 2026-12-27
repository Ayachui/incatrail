import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../services/export_service.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/photo_viewer_dialog.dart';
import '../widgets/recurring_apply_sheet.dart';
import '../widgets/transaction_sheet.dart';
import '../widgets/update_dialog.dart';
import 'settings_screen.dart';

class LedgerScreen extends StatelessWidget {
  const LedgerScreen({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  Future<void> _editActualBalance(
    BuildContext context,
    PeriodSummary summary,
  ) async {
    final ctrl = TextEditingController(
      text: summary.period.actualBalanceCents == null
          ? ''
          : formatPlainAmount(summary.period.actualBalanceCents!, forInput: true),
    );
    final result = await showDialog<({bool save, int? value})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Фактический остаток'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Общая сумма на счёте (единый баланс в USD):',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: tabularStyle(
                const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              decoration: const InputDecoration(
                prefixText: '\$ ',
                hintText: '0,00',
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                ctrl.text = formatPlainAmount(
                  summary.calculatedBalanceCents,
                  forInput: true,
                );
              },
              icon: const Icon(Icons.auto_fix_high, size: 16),
              label: Text(
                'Подставить расчётный (${formatUsd(summary.calculatedBalanceCents)})',
              ),
            ),
          ],
        ),
        actions: [
          if (summary.period.actualBalanceCents != null)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop((save: true, value: null)),
              child: const Text('Очистить'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop((save: false, value: null)),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final raw = ctrl.text.trim();
              if (raw.isEmpty) {
                Navigator.of(ctx).pop((save: true, value: null));
                return;
              }
              final parsed = parseUsdToCents(raw, allowNegative: true);
              if (parsed == null) return;
              Navigator.of(ctx).pop((save: true, value: parsed));
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && result.save) {
      await controller.setActualBalance(summary.period.id, result.value);
    }
  }

  Future<void> _editFirstOpeningBalance(
    BuildContext context,
    PeriodSummary summary,
  ) async {
    final ctrl = TextEditingController(
      text: formatPlainAmount(summary.period.openingBalanceCents, forInput: true),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Начальный остаток'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Входной остаток самого первого периода (может быть отрицательным, например -22,75):',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: tabularStyle(
                const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              decoration: const InputDecoration(
                prefixText: '\$ ',
                hintText: '-22,75',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = parseUsdToCents(ctrl.text, allowNegative: true);
              if (parsed != null) Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) {
      await controller.setFirstPeriodOpeningBalance(summary.period.id, result);
    }
  }

  Future<void> _confirmApprove(
    BuildContext context,
    PeriodSummary summary,
  ) async {
    final String bodyText;
    if (summary.hasDiscrepancy) {
      bodyText =
          'Расчётный остаток ${formatUsd(summary.calculatedBalanceCents)} с учётом принятого расхождения ${formatUsd(summary.differenceCents!)} даёт фактический остаток ${formatUsd(summary.acceptedClosingCents)}.\n\nИменно ${formatUsd(summary.acceptedClosingCents)} будет зафиксировано и перенесено в следующий период.';
    } else if (summary.isBalanced) {
      bodyText =
          'Остаток ${formatUsd(summary.acceptedClosingCents)} сходится и будет зафиксирован для следующего периода.';
    } else {
      bodyText =
          'Фактический остаток не указан. Будет зафиксирован расчётный остаток ${formatUsd(summary.calculatedBalanceCents)}.';
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Утвердить «${summary.period.name}»?'),
        content: Text(bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Утвердить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.approvePeriod(summary.period.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Период «${summary.period.name}» утверждён и зафиксирован')),
        );
      }
    }
  }

  Future<void> _confirmUnapprove(
    BuildContext context,
    PeriodSummary summary,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Разблокировать период?'),
        content: Text(
          'Период «${summary.period.name}» снова станет доступным для редактирования. Изменения повлияют на переносимый остаток следующего периода.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Разблокировать'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.unapprovePeriod(summary.period.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = controller.selectedSummary;
    final update = controller.availableUpdate;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            Image.asset(
              'assets/images/inca_mark.png',
              height: 24,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            const Text(
              'Ledger',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.brand,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          if (summary != null)
            IconButton(
              tooltip: 'Поделиться сводкой',
              icon: const Icon(Icons.ios_share_outlined, size: 22),
              onPressed: () => ExportService.shareText(
                [summary],
                cacaoBeanCostCents: controller.cacaoBeanCostCents,
              ),
            ),
          Stack(
            children: [
              IconButton(
                tooltip: 'Настройки',
                icon: const Icon(Icons.settings_outlined, size: 22),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SettingsScreen(controller: controller),
                    ),
                  );
                },
              ),
              if (update != null)
                const Positioned(
                  right: 10,
                  top: 10,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.expense,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(width: 8, height: 8),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: summary == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textMuted),
                    SizedBox(height: 12),
                    Text(
                      'Нет периодов',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Создайте первый период на вкладке «Периоды».',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                if (update != null && !controller.updateBannerDismissed) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                    decoration: BoxDecoration(
                      color: AppColors.brandSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.brandBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.system_update_outlined, size: 19, color: AppColors.brand),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Доступна версия ${update.versionName}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brand,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.brand,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => UpdateDialog.show(
                            context,
                            update: update,
                            updateService: controller.updateService,
                          ),
                          child: const Text(
                            'Обновить',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, size: 17, color: AppColors.brand),
                          onPressed: controller.dismissUpdateBanner,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Period Switcher Row
                _PeriodSwitcher(
                  controller: controller,
                  selected: summary,
                ),
                const SizedBox(height: 12),

                // Approved banner
                if (summary.period.isApproved) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.incomeSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.income.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline, size: 18, color: AppColors.income),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            summary.hasDiscrepancy
                                ? 'Период утверждён — принят остаток ${formatUsd(summary.closingForChainCents)} (расхождение ${formatUsd(summary.differenceCents!)} учтено)'
                                : 'Период утверждён — остаток ${formatUsd(summary.closingForChainCents)} зафиксирован',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.income,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.income,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => _confirmUnapprove(context, summary),
                          child: const Text('Открыть'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Balance reconciliation card
                _ReconciliationCard(
                  summary: summary,
                  isFirstPeriod: summary.previousPeriodName == null,
                  onTapActual: () => _editActualBalance(context, summary),
                  onTapOpening: summary.previousPeriodName == null && !summary.period.isApproved
                      ? () => _editFirstOpeningBalance(context, summary)
                      : null,
                  onApprove: !summary.period.isApproved
                      ? () => _confirmApprove(context, summary)
                      : null,
                ),
                const SizedBox(height: 20),

                // Expenses Section
                Row(
                  children: [
                    const Text(
                      'РАСХОДЫ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatUsd(summary.totalExpenseCents),
                      style: tabularStyle(
                        const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.expense,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (!summary.period.isApproved)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          backgroundColor: AppColors.brandSoft,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () => RecurringApplySheet.show(
                          context,
                          controller: controller,
                          periodId: summary.period.id,
                        ),
                        icon: const Icon(Icons.repeat, size: 15),
                        label: const Text(
                          '+ Постоянные',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _TransactionsCard(
                  items: summary.expenses,
                  isExpense: true,
                  emptyText: 'Расходов пока нет',
                  readOnly: summary.period.isApproved,
                  onTapItem: (tx) {
                    if (summary.period.isApproved) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Период утверждён. Нажмите «Открыть», чтобы редактировать.'),
                        ),
                      );
                      return;
                    }
                    TransactionSheet.show(
                      context,
                      controller: controller,
                      periodId: summary.period.id,
                      existing: tx,
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Incomes Section
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'ПРИХОДЫ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatUsd(summary.totalIncomeCents, showPlus: true),
                          style: tabularStyle(
                            const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.income,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!summary.period.isApproved)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.brand,
                              backgroundColor: AppColors.brandSoft,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onPressed: () => TransactionSheet.show(
                              context,
                              controller: controller,
                              periodId: summary.period.id,
                              initialType: TransactionType.income,
                              initialBeanMode: true,
                            ),
                            icon: const Icon(Icons.spa_outlined, size: 15),
                            label: const Text(
                              '+ Какао-бобы',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.income,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => TransactionSheet.show(
                              context,
                              controller: controller,
                              periodId: summary.period.id,
                              initialType: TransactionType.income,
                            ),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text(
                              'Приход',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _TransactionsCard(
                  items: summary.incomes,
                  isExpense: false,
                  emptyText: 'Приходов пока нет',
                  readOnly: summary.period.isApproved,
                  cacaoBeanCostCents: controller.cacaoBeanCostCents,
                  onTapItem: (tx) {
                    if (summary.period.isApproved) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Период утверждён. Нажмите «Открыть», чтобы редактировать.'),
                        ),
                      );
                      return;
                    }
                    TransactionSheet.show(
                      context,
                      controller: controller,
                      periodId: summary.period.id,
                      existing: tx,
                    );
                  },
                ),
              ],
            ),
      floatingActionButton: (summary != null && !summary.period.isApproved)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              elevation: 2,
              onPressed: () => TransactionSheet.show(
                context,
                controller: controller,
                periodId: summary.period.id,
              ),
              icon: const Icon(Icons.add),
              label: const Text(
                'Запись',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }
}

class _PeriodSwitcher extends StatelessWidget {
  const _PeriodSwitcher({
    required this.controller,
    required this.selected,
  });

  final LedgerController controller;
  final PeriodSummary selected;

  @override
  Widget build(BuildContext context) {
    final reversed = controller.summaries.reversed.toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.date_range_outlined, size: 19, color: AppColors.brand),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: selected.period.id,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                items: reversed.map((s) {
                  return DropdownMenuItem<int>(
                    value: s.period.id,
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            s.period.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (s.period.isApproved)
                          const Icon(Icons.lock, size: 14, color: AppColors.income)
                        else if (s.hasDiscrepancy)
                          const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.warning),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id != null) controller.selectPeriod(id);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReconciliationCard extends StatelessWidget {
  const _ReconciliationCard({
    required this.summary,
    required this.isFirstPeriod,
    required this.onTapActual,
    required this.onTapOpening,
    required this.onApprove,
  });

  final PeriodSummary summary;
  final bool isFirstPeriod;
  final VoidCallback onTapActual;
  final VoidCallback? onTapOpening;
  final VoidCallback? onApprove;

  @override
  Widget build(BuildContext context) {
    final diff = summary.differenceCents;
    final Color badgeBg;
    final Color badgeColor;
    final String badgeText;

    if (diff == null) {
      badgeBg = AppColors.brandSoft;
      badgeColor = AppColors.brand;
      badgeText = 'Укажите факт';
    } else if (diff == 0) {
      badgeBg = AppColors.incomeSoft;
      badgeColor = AppColors.income;
      badgeText = 'Сходится ✓';
    } else {
      badgeBg = AppColors.warningSoft;
      badgeColor = AppColors.warning;
      badgeText = 'Разница ${formatUsd(diff)}';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'СВЕРКА БАЛАНСА',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: tabularStyle(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Расчётный остаток',
                        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatUsd(summary.calculatedBalanceCents),
                        style: tabularStyle(
                          const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.brand,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onTapActual,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'Факт на счёте',
                              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.edit_outlined, size: 13, color: AppColors.textSecondary),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          summary.period.actualBalanceCents == null
                              ? 'Не указан'
                              : formatUsd(summary.period.actualBalanceCents!),
                          style: tabularStyle(
                            TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: summary.period.actualBalanceCents == null
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onTapOpening,
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Прошлый',
                              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                            ),
                            if (summary.openingIsLocked) ...[
                              const SizedBox(width: 3),
                              const Icon(Icons.lock, size: 11, color: AppColors.textMuted),
                            ] else if (isFirstPeriod && onTapOpening != null) ...[
                              const SizedBox(width: 3),
                              const Icon(Icons.edit_outlined, size: 11, color: AppColors.textMuted),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatUsd(summary.period.openingBalanceCents),
                          style: tabularStyle(
                            const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Приход',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatUsd(summary.totalIncomeCents, showPlus: true),
                        style: tabularStyle(
                          const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.income,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Расход',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '-${formatUsd(summary.totalExpenseCents)}',
                        style: tabularStyle(
                          const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.expense,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (diff != null && diff != 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 17, color: AppColors.warning),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        diff < 0
                            ? 'На счёте меньше расчётного на ${formatUsd(diff.abs())} — возможно, не записан расход.'
                            : 'На счёте больше расчётного на ${formatUsd(diff)} — возможно, не записан приход.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (onApprove != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onApprove,
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: const Text('Утвердить период и зафиксировать остаток'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard({
    required this.items,
    required this.isExpense,
    required this.emptyText,
    required this.readOnly,
    required this.onTapItem,
    this.cacaoBeanCostCents = kDefaultCacaoCostPerKgCents,
  });

  final List<LedgerTransaction> items;
  final bool isExpense;
  final String emptyText;
  final bool readOnly;
  final ValueChanged<LedgerTransaction> onTapItem;
  final int cacaoBeanCostCents;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
        ),
      );
    }

    final amountColor = isExpense ? AppColors.expense : AppColors.income;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(indent: 16),
        itemBuilder: (context, idx) {
          final tx = items[idx];
          final hasComment = tx.comment != null && tx.comment!.trim().isNotEmpty;
          final hasDate = tx.entryDate != null && tx.entryDate!.trim().isNotEmpty;
          final hasPhoto = tx.photoPath != null && tx.photoPath!.trim().isNotEmpty;
          final beanLabel = tx.isBeanPurchase
              ? '${formatKgRu(tx.beanKg!)} × ${formatUsd(tx.beanRateCents ?? cacaoBeanCostCents)}/кг'
              : null;

          return InkWell(
            onTap: () => onTapItem(tx),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (hasPhoto) ...[
                    GestureDetector(
                      onTap: () => PhotoViewerDialog.show(
                        context,
                        photoPath: tx.photoPath!,
                        caption: '${tx.categoryName} — ${formatUsd(tx.amountCents)}',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 40,
                          height: 40,
                          color: AppColors.surfaceAlt,
                          child: File(tx.photoPath!).existsSync()
                              ? Image.file(File(tx.photoPath!), fit: BoxFit.cover)
                              : const Icon(Icons.photo_outlined, size: 18, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.categoryName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (beanLabel != null || hasComment || hasDate) ...[
                          const SizedBox(height: 3),
                          Text(
                            [
                              ?beanLabel,
                              if (hasDate) formatDateRu(tx.entryDate),
                              if (hasComment) tx.comment!.trim(),
                            ].join(' • '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isExpense ? formatUsd(tx.amountCents) : formatUsd(tx.amountCents, showPlus: true),
                    style: tabularStyle(
                      TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: amountColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
