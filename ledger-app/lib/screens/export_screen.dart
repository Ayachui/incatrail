import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../services/export_service.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key, required this.controller});

  final LedgerController controller;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _isAnnual = false;
  int? _selectedYear;
  bool _includePhotosInPdf = true;
  bool _busy = false;

  List<PeriodSummary> _resolveTargets() {
    if (_isAnnual) {
      final years = widget.controller.availableYears;
      final year = (_selectedYear != null && years.contains(_selectedYear))
          ? _selectedYear!
          : years.first;
      return widget.controller.summariesForYear(year);
    }
    final sel = widget.controller.selectedSummary;
    return sel == null ? const [] : [sel];
  }

  int? _resolveAnnualYear() {
    if (!_isAnnual) return null;
    final years = widget.controller.availableYears;
    return (_selectedYear != null && years.contains(_selectedYear))
        ? _selectedYear!
        : years.first;
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaries = widget.controller.summaries;
    final years = widget.controller.availableYears;
    final activeYear = (_selectedYear != null && years.contains(_selectedYear))
        ? _selectedYear!
        : years.first;
    final targets = _resolveTargets();
    final annualYear = _resolveAnnualYear();

    final sumIncome = targets.fold<int>(0, (a, s) => a + s.totalIncomeCents);
    final sumExpense = targets.fold<int>(0, (a, s) => a + s.totalExpenseCents);
    final photoCount = targets.fold<int>(
      0,
      (a, s) => a + s.transactions.where((t) => t.photoPath != null && t.photoPath!.isNotEmpty).length,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Отчёт партнёру',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
      body: summaries.isEmpty
          ? const Center(
              child: Text(
                'Нет данных для выгрузки',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // Scope toggle
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ScopeBtn(
                          label: 'Один период',
                          selected: !_isAnnual,
                          onTap: () => setState(() => _isAnnual = false),
                        ),
                      ),
                      Expanded(
                        child: _ScopeBtn(
                          label: 'Весь год',
                          selected: _isAnnual,
                          onTap: () => setState(() => _isAnnual = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Period or Year selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: _isAnnual
                      ? DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: activeYear,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            items: years
                                .map((y) => DropdownMenuItem(value: y, child: Text('Год $y')))
                                .toList(),
                            onChanged: (y) => setState(() => _selectedYear = y),
                          ),
                        )
                      : DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: widget.controller.selectedSummary?.period.id,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            items: summaries.reversed
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.period.id,
                                    child: Text(s.period.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              if (id != null) widget.controller.selectPeriod(id);
                            },
                          ),
                        ),
                ),
                const SizedBox(height: 14),

                // Preview summary card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          annualYear != null
                              ? 'Год $annualYear (${targets.length} пер.)'
                              : targets.first.period.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brand,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _PreviewCol(
                                label: 'Приход',
                                value: formatUsd(sumIncome, showPlus: true),
                                color: AppColors.income,
                              ),
                            ),
                            Expanded(
                              child: _PreviewCol(
                                label: 'Расход',
                                value: formatUsd(sumExpense),
                                color: AppColors.expense,
                              ),
                            ),
                            Expanded(
                              child: _PreviewCol(
                                label: annualYear != null ? 'Итог. остаток' : 'Принятый ост.',
                                value: formatUsd(
                                  targets.isNotEmpty ? targets.last.closingForChainCents : 0,
                                ),
                                color: AppColors.textPrimary,
                                alignEnd: true,
                              ),
                            ),
                          ],
                        ),
                        if (annualYear != null) ...[
                          Builder(builder: (_) {
                            final sumDiff = targets.fold<int>(
                              0,
                              (a, s) => a + (s.differenceCents ?? 0),
                            );
                            if (sumDiff == 0) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Принятые расхождения: ${formatUsd(sumDiff, showPlus: true)}',
                                style: tabularStyle(
                                  const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                        Builder(builder: (_) {
                          final totalKg = targets.fold<double>(
                            0.0,
                            (a, s) => a + s.totalBeanKg,
                          );
                          final totalBeanCents = targets.fold<int>(
                            0,
                            (a, s) => a + s.totalBeanIncomeCents,
                          );
                          if (totalKg <= 0) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Сухие какао-бобы: ${formatKgRu(totalKg)} (${formatUsd(totalBeanCents)})',
                              style: tabularStyle(
                                const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brand,
                                ),
                              ),
                            ),
                          );
                        }),
                        if (photoCount > 0) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Прикреплённых фото чеков: $photoCount',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                const Text(
                  'ФОРМАТ ОТПРАВКИ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),

                if (_busy) ...[
                  const LinearProgressIndicator(color: AppColors.brand),
                  const SizedBox(height: 10),
                ],

                // Excel card
                _ExportFormatCard(
                  icon: Icons.table_chart_outlined,
                  iconColor: const Color(0xFF1D6F42),
                  iconBg: const Color(0xFFE9F5EE),
                  title: 'Таблица Excel (.xlsx)',
                  subtitle: annualYear != null
                      ? 'Листы по всем периодам + сводный лист «Год $annualYear» с категориями и себестоимостью'
                      : 'Знакомая структура ведомости со сверкой баланса и себестоимостью бобов',
                  buttonLabel: 'Отправить Excel',
                  onPressed: _busy || targets.isEmpty
                      ? null
                      : () => _runAction(
                            () => ExportService.shareExcel(
                              targets,
                              annualYear: annualYear,
                              cacaoBeanCostCents: widget.controller.cacaoBeanCostCents,
                            ),
                          ),
                ),
                const SizedBox(height: 12),

                // PDF card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.expenseSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.expense),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PDF-ведомость',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Оформленный отчёт с логотипом Inca, кириллицей и структурой себестоимости',
                                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.brand,
                          value: _includePhotosInPdf,
                          onChanged: (v) => setState(() => _includePhotosInPdf = v),
                          title: Text(
                            'Включить фото чеков${photoCount > 0 ? ' ($photoCount)' : ''}',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FilledButton.icon(
                          onPressed: _busy || targets.isEmpty
                              ? null
                              : () => _runAction(
                                    () => ExportService.sharePdf(
                                      targets,
                                      includePhotos: _includePhotosInPdf,
                                      annualYear: annualYear,
                                      cacaoBeanCostCents: widget.controller.cacaoBeanCostCents,
                                    ),
                                  ),
                          icon: const Icon(Icons.ios_share_outlined, size: 18),
                          label: const Text('Отправить PDF'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Text summary card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.brandSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.chat_outlined, color: AppColors.brand),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Текстовая сводка',
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Компактное сообщение прямо в WhatsApp или Telegram',
                                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: targets.isEmpty
                                    ? null
                                    : () async {
                                        final text = generateTextReport(
                                          targets,
                                          annualYear: annualYear,
                                          cacaoBeanCostCents: widget.controller.cacaoBeanCostCents,
                                        );
                                        await Clipboard.setData(ClipboardData(text: text));
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Сводка скопирована')),
                                          );
                                        }
                                      },
                                icon: const Icon(Icons.copy_outlined, size: 17),
                                label: const Text('Копировать'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _busy || targets.isEmpty
                                    ? null
                                    : () => _runAction(
                                          () => ExportService.shareText(
                                            targets,
                                            annualYear: annualYear,
                                            cacaoBeanCostCents: widget.controller.cacaoBeanCostCents,
                                          ),
                                        ),
                                icon: const Icon(Icons.send_outlined, size: 17),
                                label: const Text('Поделиться'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ScopeBtn extends StatelessWidget {
  const _ScopeBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.brand : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PreviewCol extends StatelessWidget {
  const _PreviewCol({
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
            TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    );
  }
}

class _ExportFormatCard extends StatelessWidget {
  const _ExportFormatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.ios_share_outlined, size: 18),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
