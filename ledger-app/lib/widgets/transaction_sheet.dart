import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../services/photo_service.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'photo_viewer_dialog.dart';

class TransactionSheet extends StatefulWidget {
  const TransactionSheet({
    super.key,
    required this.controller,
    required this.periodId,
    this.existing,
    this.initialType = TransactionType.expense,
    this.initialBeanMode = false,
  });

  final LedgerController controller;
  final int periodId;
  final LedgerTransaction? existing;
  final TransactionType initialType;
  final bool initialBeanMode;

  static Future<void> show(
    BuildContext context, {
    required LedgerController controller,
    required int periodId,
    LedgerTransaction? existing,
    TransactionType initialType = TransactionType.expense,
    bool initialBeanMode = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => TransactionSheet(
        controller: controller,
        periodId: periodId,
        existing: existing,
        initialType: initialType,
        initialBeanMode: initialBeanMode,
      ),
    );
  }

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  final _photoService = PhotoService();
  late TransactionType _type;
  late bool _beanMode;
  late int _beanRateCents;
  late TextEditingController _amountCtrl;
  late TextEditingController _kgCtrl;
  late TextEditingController _categorySearchCtrl;
  late TextEditingController _commentCtrl;
  String? _selectedCategory;
  String? _entryDate;
  String? _photoPath;
  bool _photoIsTempNew = false;
  ({int width, int height, int bytes})? _photoMeta;
  bool _pickingPhoto = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _beanMode = ex?.isBeanPurchase ?? widget.initialBeanMode;
    _type = _beanMode ? TransactionType.income : (ex?.type ?? widget.initialType);
    _beanRateCents = ex?.beanRateCents ?? widget.controller.cacaoBeanCostCents;
    _amountCtrl = TextEditingController(
      text: ex != null ? formatPlainAmount(ex.amountCents, forInput: true) : '',
    );
    _kgCtrl = TextEditingController(
      text: ex?.beanKg != null ? formatKgRu(ex!.beanKg!, withUnit: false) : '',
    );
    _selectedCategory = ex?.categoryName ??
        (_beanMode ? kDefaultBeanPurchaseCategory : null);
    _categorySearchCtrl = TextEditingController();
    _commentCtrl = TextEditingController(text: ex?.comment ?? '');
    _entryDate = ex?.entryDate;
    _photoPath = ex?.photoPath;
    if (_photoPath != null) {
      _loadPhotoMeta(_photoPath!);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _kgCtrl.dispose();
    _categorySearchCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPhotoMeta(String path) async {
    final meta = await _photoService.inspectPhoto(path);
    if (mounted) {
      setState(() => _photoMeta = meta);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() {
      _pickingPhoto = true;
      _error = null;
    });
    try {
      final newPath = await _photoService.pickAndSavePhoto(source);
      if (newPath != null && mounted) {
        if (_photoIsTempNew && _photoPath != null) {
          await _photoService.deletePhotoFile(_photoPath);
        }
        setState(() {
          _photoPath = newPath;
          _photoIsTempNew = true;
        });
        await _loadPhotoMeta(newPath);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Не удалось добавить фото: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _pickingPhoto = false);
      }
    }
  }

  Future<void> _removePhoto() async {
    final toDelete = _photoIsTempNew ? _photoPath : null;
    setState(() {
      _photoPath = null;
      _photoMeta = null;
      _photoIsTempNew = false;
    });
    if (toDelete != null) {
      await _photoService.deletePhotoFile(toDelete);
    }
  }

  Future<void> _selectOrCreateCategory(String rawName) async {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return;
    try {
      final cat = await widget.controller.ensureCategory(trimmed);
      if (mounted) {
        setState(() {
          _selectedCategory = cat.name;
          _categorySearchCtrl.clear();
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _promptNewCategoryDialog() async {
    final ctrl = TextEditingController(text: _categorySearchCtrl.text.trim());
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая категория'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Например: упаковка, курьер...'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (created != null && created.trim().isNotEmpty) {
      await _selectOrCreateCategory(created);
    }
  }

  Future<void> _pickDate() async {
    final initial = _entryDate != null
        ? (DateTime.tryParse(_entryDate!) ?? DateTime.now())
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
      helpText: 'Дата операции',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (picked != null && mounted) {
      setState(() => _entryDate = toIsoDate(picked));
    }
  }

  Future<void> _editBatchRate() async {
    final ctrl = TextEditingController(
      text: formatPlainAmount(_beanRateCents, forInput: true),
    );
    final updated = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ставка для этой партии'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Цена за 1 кг сухих бобов (USD). Базовая ставка меняется в Настройках.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: tabularStyle(
                const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              decoration: const InputDecoration(prefixText: '\$ '),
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
            child: const Text('Применить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated != null && mounted) {
      setState(() => _beanRateCents = updated);
    }
  }

  Future<void> _save() async {
    int cents;
    double? beanKg;
    int? beanRate;

    if (_beanMode && _type == TransactionType.income) {
      final kg = parseKg(_kgCtrl.text);
      if (kg == null || kg <= 0) {
        setState(() => _error = 'Введите количество килограммов больше 0');
        return;
      }
      cents = computeBeanIncomeCents(kg, _beanRateCents);
      if (cents <= 0) {
        setState(() => _error = 'Рассчитанная сумма должна быть больше \$0,00');
        return;
      }
      beanKg = kg;
      beanRate = _beanRateCents;
    } else {
      final parsed = parseUsdToCents(_amountCtrl.text, allowNegative: false);
      if (parsed == null || parsed <= 0) {
        setState(() => _error = 'Введите сумму больше \$0,00');
        return;
      }
      cents = parsed;
    }

    var categoryName = _selectedCategory;
    if ((categoryName == null || categoryName.trim().isEmpty) &&
        _categorySearchCtrl.text.trim().isNotEmpty) {
      categoryName = _categorySearchCtrl.text.trim();
    }
    if (categoryName == null || categoryName.trim().isEmpty) {
      setState(() => _error = 'Выберите или добавьте категорию');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (widget.existing == null) {
        await widget.controller.addTransaction(
          periodId: widget.periodId,
          type: _type,
          categoryName: categoryName,
          amountCents: cents,
          comment: _commentCtrl.text,
          photoPath: _photoPath,
          entryDate: _entryDate,
          beanKg: beanKg,
          beanRateCents: beanRate,
        );
      } else {
        await widget.controller.updateTransaction(
          original: widget.existing!,
          type: _type,
          categoryName: categoryName,
          amountCents: cents,
          comment: _commentCtrl.text,
          photoPath: _photoPath,
          entryDate: _entryDate,
          beanKg: beanKg,
          beanRateCents: beanRate,
        );
      }
      _photoIsTempNew = false;
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Ошибка сохранения: $e';
          _saving = false;
        });
      }
    }
  }

  Future<void> _confirmDelete() async {
    final ex = widget.existing;
    if (ex == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        content: Text('${ex.categoryName} — ${formatUsd(ex.amountCents)}'),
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
    if (confirmed == true) {
      if (_photoIsTempNew && _photoPath != null) {
        await _photoService.deletePhotoFile(_photoPath);
      }
      await widget.controller.deleteTransaction(ex);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = _type == TransactionType.expense;
    final accent = isExpense ? AppColors.expense : AppColors.income;
    final accentSoft = isExpense ? AppColors.expenseSoft : AppColors.incomeSoft;
    final query = _categorySearchCtrl.text.trim().toLowerCase();

    final allCats = widget.controller.categories;
    final filteredCats = query.isEmpty
        ? allCats
        : allCats.where((c) => c.name.toLowerCase().contains(query)).toList();
    final hasExactMatch = query.isNotEmpty &&
        allCats.any((c) => c.name.trim().toLowerCase() == query);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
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
                  Expanded(
                    child: Text(
                      widget.existing == null ? 'Новая запись' : 'Редактировать запись',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      tooltip: 'Удалить',
                      icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                      onPressed: _saving ? null : _confirmDelete,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: () {
                      if (_photoIsTempNew && _photoPath != null) {
                        _photoService.deletePhotoFile(_photoPath);
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Type toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TypeTab(
                              label: 'Расход',
                              selected: isExpense,
                              activeColor: AppColors.expense,
                              activeBg: AppColors.expenseSoft,
                              onTap: () => setState(() {
                                _type = TransactionType.expense;
                                _beanMode = false;
                              }),
                            ),
                          ),
                          Expanded(
                            child: _TypeTab(
                              label: 'Приход',
                              selected: !isExpense,
                              activeColor: AppColors.income,
                              activeBg: AppColors.incomeSoft,
                              onTap: () => setState(() => _type = TransactionType.income),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isExpense) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() {
                            _beanMode = !_beanMode;
                            if (_beanMode && (_selectedCategory == null || _selectedCategory!.isEmpty)) {
                              _selectedCategory = kDefaultBeanPurchaseCategory;
                            }
                            _error = null;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _beanMode ? AppColors.brandSoft : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _beanMode ? AppColors.brand : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.spa_outlined,
                                size: 18,
                                color: _beanMode ? AppColors.brand : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Покупка сухих какао-бобов (по кг)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: _beanMode ? AppColors.brand : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Switch(
                                value: _beanMode,
                                activeThumbColor: AppColors.brand,
                                onChanged: (v) {
                                  setState(() {
                                    _beanMode = v;
                                    if (_beanMode &&
                                        (_selectedCategory == null || _selectedCategory!.isEmpty)) {
                                      _selectedCategory = kDefaultBeanPurchaseCategory;
                                    }
                                    _error = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    if (_beanMode && !isExpense) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Произведено (кг)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: AppColors.brandSoft,
                            side: const BorderSide(color: AppColors.brandBorder),
                            avatar: const Icon(Icons.edit_outlined, size: 14, color: AppColors.brand),
                            label: Text(
                              'Ставка: ${formatUsd(_beanRateCents)} / кг',
                              style: tabularStyle(
                                const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brand,
                                ),
                              ),
                            ),
                            onPressed: _editBatchRate,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _kgCtrl,
                        autofocus: widget.existing == null,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        style: tabularStyle(
                          const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.income,
                          ),
                        ),
                        decoration: InputDecoration(
                          suffixText: 'кг',
                          suffixStyle: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: AppColors.income.withValues(alpha: 0.75),
                          ),
                          hintText: '0',
                          fillColor: AppColors.incomeSoft.withValues(alpha: 0.6),
                        ),
                      ),
                      Builder(builder: (_) {
                        final kg = parseKg(_kgCtrl.text);
                        final totalCents = kg != null ? computeBeanIncomeCents(kg, _beanRateCents) : 0;
                        final breakdown = computeCacaoCostBreakdown(totalCents);
                        return Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.incomeSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.income.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Сумма на приход:',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.income,
                                    ),
                                  ),
                                  Text(
                                    formatUsd(totalCents, showPlus: true),
                                    style: tabularStyle(
                                      const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.income,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (totalCents > 0) ...[
                                const SizedBox(height: 8),
                                Divider(color: AppColors.income.withValues(alpha: 0.2)),
                                const SizedBox(height: 6),
                                ...breakdown.map((item) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item.label} (${formatPercentRu(item.percent)})',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: item.isMargin
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            formatUsd(item.amountCents),
                                            style: tabularStyle(
                                              TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: item.isMargin
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                              ],
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      // Manual amount input
                      const Text(
                        'Сумма (USD)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _amountCtrl,
                        autofocus: widget.existing == null,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: tabularStyle(
                          TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        decoration: InputDecoration(
                          prefixText: '\$ ',
                          prefixStyle: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: accent.withValues(alpha: 0.7),
                          ),
                          hintText: '0,00',
                          fillColor: accentSoft.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Unified Category picker
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Категория',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _promptNewCategoryDialog,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          ),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Новая'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (_selectedCategory != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.brandSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.brandBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, size: 18, color: AppColors.brand),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedCategory!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brand,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => setState(() => _selectedCategory = null),
                              child: const Icon(Icons.close, size: 18, color: AppColors.brand),
                            ),
                          ],
                        ),
                      ),
                    TextField(
                      controller: _categorySearchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 20),
                        hintText: 'Поиск или новая категория...',
                        suffixIcon: _categorySearchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () => setState(() => _categorySearchCtrl.clear()),
                              )
                            : null,
                      ),
                    ),
                    if (query.isNotEmpty && !hasExactMatch) ...[
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _selectOrCreateCategory(_categorySearchCtrl.text),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.brandSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.brandBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.add_circle_outline, size: 18, color: AppColors.brand),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Добавить «${_categorySearchCtrl.text.trim()}»',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.brand,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: filteredCats.map((cat) {
                        final selected = _selectedCategory?.toLowerCase() == cat.name.toLowerCase();
                        return ChoiceChip(
                          label: Text(cat.name),
                          selected: selected,
                          selectedColor: AppColors.brandSoft,
                          backgroundColor: AppColors.surfaceAlt,
                          side: BorderSide(
                            color: selected ? AppColors.brand : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected ? AppColors.brand : AppColors.textPrimary,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedCategory = cat.name;
                              _categorySearchCtrl.clear();
                              _error = null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    // Comment
                    const Text(
                      'Комментарий (необязательно)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _commentCtrl,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Например: потом отдельный расчёт',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Date & Photo row
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_outlined, size: 17),
                            label: Text(
                              _entryDate == null ? 'Дата (опц.)' : formatDateRu(_entryDate),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_entryDate != null) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Убрать дату',
                            icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                            onPressed: () => setState(() => _entryDate = null),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Photo section
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickingPhoto ? null : () => _pickPhoto(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined, size: 18),
                            label: const Text('Камера'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickingPhoto ? null : () => _pickPhoto(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: const Text('Галерея'),
                          ),
                        ),
                      ],
                    ),
                    if (_pickingPhoto) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(color: AppColors.brand),
                    ],
                    if (_photoPath != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => PhotoViewerDialog.show(
                                context,
                                photoPath: _photoPath!,
                                caption: _selectedCategory,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: File(_photoPath!).existsSync()
                                      ? Image.file(File(_photoPath!), fit: BoxFit.cover)
                                      : const Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Фото чека прикреплено',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _photoMeta != null && _photoMeta!.width > 0
                                        ? '${_photoMeta!.width}×${_photoMeta!.height} px • ${formatFileSizeRu(_photoMeta!.bytes)}'
                                        : 'Сжато до 1200 px',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Убрать фото',
                              icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                              onPressed: _removePhoto,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.expense,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        _saving
                            ? 'Сохранение...'
                            : (widget.existing == null ? 'Сохранить' : 'Сохранить изменения'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? activeColor.withValues(alpha: 0.4) : Colors.transparent,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? activeColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
