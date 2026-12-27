enum TransactionType {
  expense,
  income;

  String get dbValue => name;

  String get labelRu => this == TransactionType.expense ? 'Расход' : 'Приход';

  static TransactionType fromDb(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

class LedgerPeriod {
  const LedgerPeriod({
    required this.id,
    required this.name,
    required this.year,
    required this.sortOrder,
    required this.openingBalanceCents,
    required this.actualBalanceCents,
    required this.isApproved,
    required this.lockedClosingCents,
    required this.approvedAt,
    required this.createdAt,
  });

  final int id;
  final String name;
  final int year;
  final int sortOrder;
  final int openingBalanceCents;
  final int? actualBalanceCents;
  final bool isApproved;
  final int? lockedClosingCents;
  final String? approvedAt;
  final String createdAt;

  LedgerPeriod copyWith({
    int? id,
    String? name,
    int? year,
    int? sortOrder,
    int? openingBalanceCents,
    int? actualBalanceCents,
    bool clearActualBalance = false,
    bool? isApproved,
    int? lockedClosingCents,
    bool clearLockedClosing = false,
    String? approvedAt,
    bool clearApprovedAt = false,
    String? createdAt,
  }) {
    return LedgerPeriod(
      id: id ?? this.id,
      name: name ?? this.name,
      year: year ?? this.year,
      sortOrder: sortOrder ?? this.sortOrder,
      openingBalanceCents: openingBalanceCents ?? this.openingBalanceCents,
      actualBalanceCents:
          clearActualBalance ? null : (actualBalanceCents ?? this.actualBalanceCents),
      isApproved: isApproved ?? this.isApproved,
      lockedClosingCents:
          clearLockedClosing ? null : (lockedClosingCents ?? this.lockedClosingCents),
      approvedAt: clearApprovedAt ? null : (approvedAt ?? this.approvedAt),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'year': year,
        'sort_order': sortOrder,
        'opening_balance_cents': openingBalanceCents,
        'actual_balance_cents': actualBalanceCents,
        'is_approved': isApproved ? 1 : 0,
        'locked_closing_cents': lockedClosingCents,
        'approved_at': approvedAt,
        'created_at': createdAt,
      };

  factory LedgerPeriod.fromMap(Map<String, Object?> map) => LedgerPeriod(
        id: map['id'] as int,
        name: map['name'] as String,
        year: map['year'] as int,
        sortOrder: map['sort_order'] as int,
        openingBalanceCents: map['opening_balance_cents'] as int,
        actualBalanceCents: map['actual_balance_cents'] as int?,
        isApproved: (map['is_approved'] as int? ?? 0) == 1,
        lockedClosingCents: map['locked_closing_cents'] as int?,
        approvedAt: map['approved_at'] as String?,
        createdAt: map['created_at'] as String,
      );
}

class LedgerCategory {
  const LedgerCategory({
    required this.id,
    required this.name,
    required this.usageCount,
    required this.createdAt,
  });

  final int id;
  final String name;
  final int usageCount;
  final String createdAt;

  LedgerCategory copyWith({
    int? id,
    String? name,
    int? usageCount,
    String? createdAt,
  }) {
    return LedgerCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      usageCount: usageCount ?? this.usageCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'usage_count': usageCount,
        'created_at': createdAt,
      };

  factory LedgerCategory.fromMap(Map<String, Object?> map) => LedgerCategory(
        id: map['id'] as int,
        name: map['name'] as String,
        usageCount: (map['usage_count'] as int?) ?? 0,
        createdAt: map['created_at'] as String,
      );
}

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.periodId,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.amountCents,
    required this.comment,
    required this.photoPath,
    required this.entryDate,
    required this.sortOrder,
    required this.createdAt,
    this.beanKg,
    this.beanRateCents,
  });

  final int id;
  final int periodId;
  final TransactionType type;
  final int? categoryId;
  final String categoryName;
  final int amountCents;
  final String? comment;
  final String? photoPath;
  final String? entryDate;
  final int sortOrder;
  final String createdAt;
  final double? beanKg;
  final int? beanRateCents;

  bool get isBeanPurchase => beanKg != null && beanKg! > 0;

  LedgerTransaction copyWith({
    int? id,
    int? periodId,
    TransactionType? type,
    int? categoryId,
    String? categoryName,
    int? amountCents,
    String? comment,
    bool clearComment = false,
    String? photoPath,
    bool clearPhoto = false,
    String? entryDate,
    bool clearEntryDate = false,
    int? sortOrder,
    String? createdAt,
    double? beanKg,
    int? beanRateCents,
    bool clearBeanInfo = false,
  }) {
    return LedgerTransaction(
      id: id ?? this.id,
      periodId: periodId ?? this.periodId,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      amountCents: amountCents ?? this.amountCents,
      comment: clearComment ? null : (comment ?? this.comment),
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      entryDate: clearEntryDate ? null : (entryDate ?? this.entryDate),
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      beanKg: clearBeanInfo ? null : (beanKg ?? this.beanKg),
      beanRateCents: clearBeanInfo ? null : (beanRateCents ?? this.beanRateCents),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'period_id': periodId,
        'type': type.dbValue,
        'category_id': categoryId,
        'category_name': categoryName,
        'amount_cents': amountCents,
        'comment': comment,
        'photo_path': photoPath,
        'entry_date': entryDate,
        'sort_order': sortOrder,
        'created_at': createdAt,
        'bean_kg': beanKg,
        'bean_rate_cents': beanRateCents,
      };

  factory LedgerTransaction.fromMap(Map<String, Object?> map) => LedgerTransaction(
        id: map['id'] as int,
        periodId: map['period_id'] as int,
        type: TransactionType.fromDb(map['type'] as String),
        categoryId: map['category_id'] as int?,
        categoryName: map['category_name'] as String,
        amountCents: map['amount_cents'] as int,
        comment: map['comment'] as String?,
        photoPath: map['photo_path'] as String?,
        entryDate: map['entry_date'] as String?,
        sortOrder: (map['sort_order'] as int?) ?? 0,
        createdAt: map['created_at'] as String,
        beanKg: (map['bean_kg'] as num?)?.toDouble(),
        beanRateCents: map['bean_rate_cents'] as int?,
      );
}

class RecurringExpense {
  const RecurringExpense({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.amountCents,
    required this.comment,
    required this.isActive,
    required this.sortOrder,
  });

  final int id;
  final int? categoryId;
  final String categoryName;
  final int amountCents;
  final String? comment;
  final bool isActive;
  final int sortOrder;

  RecurringExpense copyWith({
    int? id,
    int? categoryId,
    String? categoryName,
    int? amountCents,
    String? comment,
    bool clearComment = false,
    bool? isActive,
    int? sortOrder,
  }) {
    return RecurringExpense(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      amountCents: amountCents ?? this.amountCents,
      comment: clearComment ? null : (comment ?? this.comment),
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'category_id': categoryId,
        'category_name': categoryName,
        'amount_cents': amountCents,
        'comment': comment,
        'is_active': isActive ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory RecurringExpense.fromMap(Map<String, Object?> map) => RecurringExpense(
        id: map['id'] as int,
        categoryId: map['category_id'] as int?,
        categoryName: map['category_name'] as String,
        amountCents: map['amount_cents'] as int,
        comment: map['comment'] as String?,
        isActive: (map['is_active'] as int? ?? 1) == 1,
        sortOrder: (map['sort_order'] as int?) ?? 0,
      );
}

class PeriodSummary {
  const PeriodSummary({
    required this.period,
    required this.transactions,
    required this.openingIsLocked,
    required this.previousPeriodName,
    this.previousDiscrepancyCents,
  });

  final LedgerPeriod period;
  final List<LedgerTransaction> transactions;
  final bool openingIsLocked;
  final String? previousPeriodName;
  final int? previousDiscrepancyCents;

  List<LedgerTransaction> get expenses =>
      transactions.where((t) => t.type == TransactionType.expense).toList();

  List<LedgerTransaction> get incomes =>
      transactions.where((t) => t.type == TransactionType.income).toList();

  List<LedgerTransaction> get beanPurchases =>
      incomes.where((t) => t.isBeanPurchase).toList();

  double get totalBeanKg =>
      beanPurchases.fold<double>(0.0, (sum, t) => sum + t.beanKg!);

  int get totalBeanIncomeCents =>
      beanPurchases.fold<int>(0, (sum, t) => sum + t.amountCents);

  int get totalExpenseCents =>
      expenses.fold<int>(0, (sum, t) => sum + t.amountCents);

  int get totalIncomeCents =>
      incomes.fold<int>(0, (sum, t) => sum + t.amountCents);

  int get calculatedBalanceCents =>
      period.openingBalanceCents + totalIncomeCents - totalExpenseCents;

  /// Effective closing balance including any accepted discrepancy:
  /// identical to `calculatedBalanceCents + (differenceCents ?? 0)`.
  int get acceptedClosingCents =>
      period.actualBalanceCents ?? calculatedBalanceCents;

  int get closingForChainCents => period.isApproved
      ? (period.lockedClosingCents ?? acceptedClosingCents)
      : acceptedClosingCents;

  int? get differenceCents => period.actualBalanceCents == null
      ? null
      : period.actualBalanceCents! - calculatedBalanceCents;

  bool get isBalanced => differenceCents == 0;

  bool get hasDiscrepancy => differenceCents != null && differenceCents != 0;
}
