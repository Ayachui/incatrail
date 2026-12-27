import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../services/export_service.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final LedgerController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _editRecurring({RecurringExpense? existing}) async {
    final catCtrl = TextEditingController(text: existing?.categoryName ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? formatPlainAmount(existing.amountCents, forInput: true) : '',
    );
    final commentCtrl = TextEditingController(text: existing?.comment ?? '');
    var isActive = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Новый постоянный расход' : 'Редактировать'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: catCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Категория',
                    hintText: 'Например: страховка Лена',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Сумма в месяц (USD)',
                    prefixText: '\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: commentCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий (опц.)',
                  ),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.brand,
                    value: isActive,
                    onChanged: (v) => setDialogState(() => isActive = v),
                    title: const Text('Активен'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await widget.controller.deleteRecurring(existing.id);
                  if (ctx.mounted) Navigator.of(ctx).pop(false);
                },
                style: TextButton.styleFrom(foregroundColor: AppColors.expense),
                child: const Text('Удалить'),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                final cents = parseUsdToCents(amountCtrl.text, allowNegative: false);
                if (catCtrl.text.trim().isEmpty || cents == null || cents <= 0) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final cents = parseUsdToCents(amountCtrl.text, allowNegative: false)!;
      if (existing == null) {
        await widget.controller.addRecurring(
          categoryName: catCtrl.text.trim(),
          amountCents: cents,
          comment: commentCtrl.text,
        );
      } else {
        await widget.controller.updateRecurring(
          id: existing.id,
          categoryName: catCtrl.text.trim(),
          amountCents: cents,
          comment: commentCtrl.text,
          isActive: isActive,
        );
      }
    }

    catCtrl.dispose();
    amountCtrl.dispose();
    commentCtrl.dispose();
  }

  Future<void> _addOrRenameCategory({LedgerCategory? existing}) async {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Новая категория' : 'Переименовать категорию'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Название категории'),
        ),
        actions: [
          if (existing != null)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.expense),
              onPressed: () async {
                await widget.controller.deleteCategory(existing.id);
                if (ctx.mounted) Navigator.of(ctx).pop(false);
              },
              child: const Text('Удалить'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) Navigator.of(ctx).pop(true);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );

    if (saved == true) {
      try {
        if (existing == null) {
          await widget.controller.ensureCategory(ctrl.text.trim());
        } else {
          await widget.controller.renameCategory(existing.id, ctrl.text.trim());
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    ctrl.dispose();
  }

  Future<void> _exportBackup() async {
    try {
      final json = await widget.controller.exportBackupJson();
      await ExportService.shareJsonBackup(json);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (res == null || res.files.isEmpty || res.files.single.path == null) return;
      final file = File(res.files.single.path!);
      final content = await file.readAsString();
      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Восстановить из копии?'),
          content: const Text(
            'Текущие периоды, операции, категории и постоянные расходы будут заменены данными из выбранного JSON-файла.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Заменить данные'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await widget.controller.importBackupJson(content);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Резервная копия успешно восстановлена')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка импорта: $e')),
        );
      }
    }
  }

  Future<void> _editCacaoBeanCost() async {
    final ctrl = TextEditingController(
      text: formatPlainAmount(widget.controller.cacaoBeanCostCents, forInput: true),
    );
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Себестоимость за 1 кг'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Фиолетовые какао-бобы (USD за 1 кг). Используется при добавлении покупки партнёром и в отчётах.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: tabularStyle(
                const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              decoration: const InputDecoration(
                prefixText: '\$ ',
                hintText: '19,87',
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
              final cents = parseUsdToCents(ctrl.text, allowNegative: false);
              if (cents != null && cents > 0) Navigator.of(ctx).pop(cents);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      await widget.controller.setCacaoBeanCostCents(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Сохранено: ${formatUsd(saved)} / кг')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final recurring = widget.controller.recurringExpenses;
        final categories = widget.controller.categories;
        final monthlyTotal = recurring
            .where((r) => r.isActive)
            .fold<int>(0, (sum, r) => sum + r.amountCents);
        final beanCostCents = widget.controller.cacaoBeanCostCents;
        final beanBreakdown = computeCacaoCostBreakdown(beanCostCents);

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Настройки',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Purple Cacao Bean Cost Section
              const Text(
                'СЕБЕСТОИМОСТЬ КАКАО-БОБОВ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Фиолетовые какао-бобы (1 кг)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatUsd(beanCostCents),
                                  style: tabularStyle(
                                    const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.brand,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _editCacaoBeanCost,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Изменить'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 10),
                      const Text(
                        'Структура себестоимости:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...beanBreakdown.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.label} (${formatPercentRu(item.percent)})',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: item.isMargin ? FontWeight.w700 : FontWeight.w500,
                                      color: item.isMargin
                                          ? AppColors.income
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatUsd(item.amountCents),
                                  style: tabularStyle(
                                    TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: item.isMargin
                                          ? AppColors.income
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Recurring Expenses Section
              Row(
                children: [
                  const Text(
                    'ПОСТОЯННЫЕ РАСХОДЫ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${formatUsd(monthlyTotal)}/мес.',
                    style: tabularStyle(
                      const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.expense,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: () => _editRecurring(),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Добавить'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Card(
                clipBehavior: Clip.antiAlias,
                child: recurring.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Нет постоянных расходов',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: recurring.length,
                        separatorBuilder: (_, _) => const Divider(indent: 16),
                        itemBuilder: (_, idx) {
                          final item = recurring[idx];
                          return ListTile(
                            onTap: () => _editRecurring(existing: item),
                            title: Text(
                              item.categoryName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: item.isActive
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                            subtitle: item.comment != null && item.comment!.isNotEmpty
                                ? Text(item.comment!)
                                : (!item.isActive ? const Text('Неактивен') : null),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatUsd(item.amountCents),
                                  style: tabularStyle(
                                    TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: item.isActive
                                          ? AppColors.expense
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Switch(
                                  value: item.isActive,
                                  activeThumbColor: AppColors.brand,
                                  onChanged: (v) => widget.controller.updateRecurring(
                                    id: item.id,
                                    categoryName: item.categoryName,
                                    amountCents: item.amountCents,
                                    comment: item.comment,
                                    isActive: v,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 22),

              // Unified Categories Section
              Row(
                children: [
                  Text(
                    'КАТЕГОРИИ (${categories.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: () => _addOrRenameCategory(),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Добавить'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Единый список для расходов и приходов. Новую категорию можно добавить и прямо при создании записи.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((cat) {
                      return ActionChip(
                        label: Text(cat.name),
                        backgroundColor: AppColors.surfaceAlt,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: () => _addOrRenameCategory(existing: cat),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Backup Section
              const Text(
                'РЕЗЕРВНАЯ КОПИЯ (JSON)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cloud_upload_outlined, color: AppColors.brand),
                      title: const Text(
                        'Сохранить копию базы',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Экспорт всех периодов и категорий в JSON'),
                      onTap: _exportBackup,
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.cloud_download_outlined, color: AppColors.brand),
                      title: const Text(
                        'Восстановить из файла',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Импорт ранее сохранённого JSON'),
                      onTap: _importBackup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // In-app Update Section
              const Text(
                'ОБНОВЛЕНИЕ ПРИЛОЖЕНИЯ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            widget.controller.availableUpdate != null
                                ? Icons.system_update_outlined
                                : Icons.verified_outlined,
                            color: widget.controller.availableUpdate != null
                                ? AppColors.brand
                                : AppColors.income,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Текущая версия: v${widget.controller.currentVersion.versionName} (сборка ${widget.controller.currentVersion.versionCode})',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.controller.availableUpdate != null
                                      ? 'Доступно обновление v${widget.controller.availableUpdate!.versionName}'
                                      : 'Автопроверка при запуске включена',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: widget.controller.availableUpdate != null
                                        ? AppColors.brand
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (widget.controller.availableUpdate != null)
                        FilledButton.icon(
                          onPressed: () => UpdateDialog.show(
                            context,
                            update: widget.controller.availableUpdate!,
                            updateService: widget.controller.updateService,
                          ),
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: Text(
                            'Обновить до v${widget.controller.availableUpdate!.versionName}',
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: widget.controller.checkingUpdate
                              ? null
                              : () async {
                                  try {
                                    final found = await widget.controller.checkForUpdateManual();
                                    if (!context.mounted) return;
                                    if (found != null) {
                                      await UpdateDialog.show(
                                        context,
                                        update: found,
                                        updateService: widget.controller.updateService,
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Установлена последняя версия'),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Не удалось проверить обновления: $e'),
                                      ),
                                    );
                                  }
                                },
                          icon: widget.controller.checkingUpdate
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh, size: 18),
                          label: Text(
                            widget.controller.checkingUpdate
                                ? 'Проверка...'
                                : 'Проверить обновления',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Brand footer
              Column(
                children: [
                  Image.asset(
                    'assets/images/inca_mark.png',
                    height: 36,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ledger',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Версия ${widget.controller.currentVersion.versionName} • Офлайн-учёт в USD',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
