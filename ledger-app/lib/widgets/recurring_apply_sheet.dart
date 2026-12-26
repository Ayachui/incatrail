import 'package:material_ui/material_ui.dart';

import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class RecurringApplySheet extends StatefulWidget {
  const RecurringApplySheet({
    super.key,
    required this.controller,
    required this.periodId,
  });

  final LedgerController controller;
  final int periodId;

  static Future<void> show(
    BuildContext context, {
    required LedgerController controller,
    required int periodId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => RecurringApplySheet(
        controller: controller,
        periodId: periodId,
      ),
    );
  }

  @override
  State<RecurringApplySheet> createState() => _RecurringApplySheetState();
}

class _RecurringApplySheetState extends State<RecurringApplySheet> {
  int _multiplier = 1;
  late Set<int> _selectedIds;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.controller.recurringExpenses
        .where((r) => r.isActive)
        .map((r) => r.id)
        .toSet();
  }

  Future<void> _apply() async {
    final chosen = widget.controller.recurringExpenses
        .where((r) => _selectedIds.contains(r.id))
        .map((r) => (item: r, multiplier: _multiplier))
        .toList();
    if (chosen.isEmpty) return;

    setState(() => _saving = true);
    await widget.controller.applyRecurringBatch(
      periodId: widget.periodId,
      items: chosen,
    );
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Добавлено записей: ${chosen.length} (×$_multiplier мес.)'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.recurringExpenses;
    final activeTotal = items
        .where((r) => _selectedIds.contains(r.id))
        .fold<int>(0, (sum, r) => sum + r.amountCents * _multiplier);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Добавить постоянные расходы',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'Список постоянных расходов пуст.\nНастроить его можно в разделе «Настройки».',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Количество месяцев',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove, size: 18),
                            onPressed: _multiplier > 1
                                ? () => setState(() => _multiplier--)
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '×$_multiplier',
                              style: tabularStyle(
                                const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brand,
                                ),
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add, size: 18),
                            onPressed: _multiplier < 24
                                ? () => setState(() => _multiplier++)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [1, 2, 3, 6, 7, 12].map((m) {
                      final sel = _multiplier == m;
                      return ChoiceChip(
                        label: Text('×$m'),
                        selected: sel,
                        selectedColor: AppColors.brandSoft,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: sel ? AppColors.brand : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setState(() => _multiplier = m),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(indent: 56),
                itemBuilder: (_, idx) {
                  final item = items[idx];
                  final checked = _selectedIds.contains(item.id);
                  return CheckboxListTile(
                    value: checked,
                    activeColor: AppColors.brand,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selectedIds.add(item.id);
                        } else {
                          _selectedIds.remove(item.id);
                        }
                      });
                    },
                    title: Text(
                      item.categoryName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${formatUsd(item.amountCents)} / мес.${item.isActive ? '' : ' • неактивен'}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    secondary: Text(
                      formatUsd(item.amountCents * _multiplier),
                      style: tabularStyle(
                        TextStyle(
                          fontWeight: FontWeight.w700,
                          color: checked ? AppColors.expense : AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: FilledButton(
                onPressed: (_saving || _selectedIds.isEmpty) ? null : _apply,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: AppColors.expense,
                ),
                child: Text(
                  _saving
                      ? 'Добавление...'
                      : 'Добавить выбранные (${formatUsd(activeTotal)})',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
