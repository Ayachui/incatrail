import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import 'balance_chain.dart';

/// Pure helper returning the 2026 seed dataset extracted from the user's Excel sheets.
/// Exposed so unit tests can verify exact seed figures without requiring a native SQLite plugin.
class SeedData2026 {
  static const List<String> categories = [
    'страховка Лена',
    'Интернет цех',
    'Старлинк',
    'чат гпт',
    'сервиэнтрега',
    'доверенность',
    'Оплата электросеть',
    'Проба пакетов для какао Алите',
    'какао закупка для образцов',
    'Расходы по отправке в Россию',
    'Андрей работа Россия',
    'Работа Женя Россия',
    'Андрей',
    'Андрей в расходы по отправке в Россию',
    'Приход Дима',
    kDefaultBeanPurchaseCategory,
  ];

  static const List<({String category, int amountCents})> recurringExpenses = [
    (category: 'страховка Лена', amountCents: 10500),
    (category: 'Интернет цех', amountCents: 5800),
    (category: 'Старлинк', amountCents: 700),
    (category: 'чат гпт', amountCents: 2400),
  ];

  static List<PeriodSummary> buildInMemorySummaries() {
    const ts = '2026-12-26T12:00:00Z';
    final catMap = <String, int>{};
    for (var i = 0; i < categories.length; i++) {
      catMap[categories[i]] = i + 1;
    }

    final periods = <LedgerPeriod>[
      const LedgerPeriod(
        id: 1,
        name: 'январь 26',
        year: 2026,
        sortOrder: 1,
        openingBalanceCents: 7923,
        actualBalanceCents: -2275,
        isApproved: true,
        lockedClosingCents: -2275,
        approvedAt: ts,
        createdAt: ts,
      ),
      const LedgerPeriod(
        id: 2,
        name: 'февраль 26',
        year: 2026,
        sortOrder: 2,
        openingBalanceCents: -2275,
        actualBalanceCents: 8325,
        isApproved: true,
        lockedClosingCents: 8325,
        approvedAt: ts,
        createdAt: ts,
      ),
      const LedgerPeriod(
        id: 3,
        name: 'март 26',
        year: 2026,
        sortOrder: 3,
        openingBalanceCents: 8325,
        actualBalanceCents: 13825,
        isApproved: true,
        lockedClosingCents: 13825,
        approvedAt: ts,
        createdAt: ts,
      ),
      const LedgerPeriod(
        id: 4,
        name: 'апрель-октябрь 26',
        year: 2026,
        sortOrder: 4,
        openingBalanceCents: 13825,
        actualBalanceCents: 29250,
        isApproved: true,
        lockedClosingCents: 29250,
        approvedAt: ts,
        createdAt: ts,
      ),
      const LedgerPeriod(
        id: 5,
        name: 'ноябрь-декабрь 26',
        year: 2026,
        sortOrder: 5,
        openingBalanceCents: 29250,
        actualBalanceCents: 214350,
        isApproved: false,
        lockedClosingCents: null,
        approvedAt: null,
        createdAt: ts,
      ),
    ];

    var txId = 1;
    LedgerTransaction mk(
      int periodId,
      TransactionType type,
      String category,
      int cents,
      int order, {
      String? comment,
    }) {
      return LedgerTransaction(
        id: txId++,
        periodId: periodId,
        type: type,
        categoryId: catMap[category],
        categoryName: category,
        amountCents: cents,
        comment: comment,
        photoPath: null,
        entryDate: null,
        sortOrder: order,
        createdAt: ts,
      );
    }

    final txByPeriod = <int, List<LedgerTransaction>>{
      1: [
        mk(1, TransactionType.expense, 'страховка Лена', 20798, 1),
        mk(1, TransactionType.expense, 'Интернет цех', 5800, 2),
        mk(1, TransactionType.expense, 'Старлинк', 700, 3),
        mk(1, TransactionType.expense, 'чат гпт', 2400, 4),
        mk(1, TransactionType.expense, 'сервиэнтрега', 500, 5),
        mk(1, TransactionType.income, 'Андрей', 20000, 1),
      ],
      2: [
        mk(2, TransactionType.expense, 'страховка Лена', 10500, 1),
        mk(2, TransactionType.expense, 'Интернет цех', 5800, 2),
        mk(2, TransactionType.expense, 'Старлинк', 700, 3),
        mk(2, TransactionType.expense, 'чат гпт', 2400, 4),
        mk(2, TransactionType.income, 'Андрей', 30000, 1),
      ],
      3: [
        mk(3, TransactionType.expense, 'страховка Лена', 10500, 1),
        mk(3, TransactionType.expense, 'Интернет цех', 5800, 2),
        mk(3, TransactionType.expense, 'Старлинк', 700, 3),
        mk(3, TransactionType.expense, 'чат гпт', 2400, 4),
        mk(3, TransactionType.expense, 'доверенность', 4600, 5),
        mk(3, TransactionType.expense, 'сервиэнтрега', 500, 6),
        mk(3, TransactionType.income, 'Андрей', 30000, 1),
      ],
      4: [
        mk(4, TransactionType.expense, 'страховка Лена', 73500, 1),
        mk(4, TransactionType.expense, 'Интернет цех', 40600, 2),
        mk(4, TransactionType.expense, 'Старлинк', 7900, 3),
        mk(4, TransactionType.expense, 'чат гпт', 16800, 4),
        mk(
          4,
          TransactionType.expense,
          'Оплата электросеть',
          7200,
          5,
          comment: 'за отключение публичной сети во время работ в прошлом году (июнь)',
        ),
        mk(4, TransactionType.expense, 'Проба пакетов для какао Алите', 950, 6),
        mk(4, TransactionType.expense, 'какао закупка для образцов', 10000, 7),
        mk(4, TransactionType.expense, 'сервиэнтрега', 800, 8),
        mk(
          4,
          TransactionType.expense,
          'Расходы по отправке в Россию',
          20000,
          9,
          comment: 'потом отдельный расчёт',
        ),
        mk(4, TransactionType.income, 'Андрей', 190000, 1),
        mk(4, TransactionType.income, 'Андрей в расходы по отправке в Россию', 20000, 2),
      ],
      5: [
        mk(5, TransactionType.expense, 'страховка Лена', 21000, 1),
        mk(5, TransactionType.expense, 'Интернет цех', 11600, 2),
        mk(5, TransactionType.expense, 'Старлинк', 2400, 3),
        mk(5, TransactionType.expense, 'чат гпт', 4800, 4),
        mk(5, TransactionType.expense, 'Андрей работа Россия', 115000, 5),
        mk(5, TransactionType.expense, 'Работа Женя Россия', 20500, 6),
        mk(5, TransactionType.income, 'Приход Дима', 360400, 1),
      ],
    };

    return computePeriodChain(periods, txByPeriod);
  }
}

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'inca_ledger.db');
    _db = await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE periods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        year INTEGER NOT NULL,
        sort_order INTEGER NOT NULL,
        opening_balance_cents INTEGER NOT NULL DEFAULT 0,
        actual_balance_cents INTEGER,
        is_approved INTEGER NOT NULL DEFAULT 0,
        locked_closing_cents INTEGER,
        approved_at TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        usage_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        period_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        category_id INTEGER,
        category_name TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        comment TEXT,
        photo_path TEXT,
        entry_date TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        bean_kg REAL,
        bean_rate_cents INTEGER,
        FOREIGN KEY (period_id) REFERENCES periods (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER,
        category_name TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        comment TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.insert('app_settings', {
      'key': 'cacao_bean_cost_cents',
      'value': kDefaultCacaoCostPerKgCents.toString(),
    });

    await _seed2026(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      final non2026 = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM periods WHERE year != 2026',
      );
      final withPhotos = await db.rawQuery(
        "SELECT COUNT(*) AS c FROM transactions WHERE photo_path IS NOT NULL AND photo_path != ''",
      );
      final hasNon2026 = ((non2026.first['c'] as int?) ?? 0) > 0;
      final hasPhotos = ((withPhotos.first['c'] as int?) ?? 0) > 0;

      if (!hasNon2026 && !hasPhotos) {
        await db.delete('transactions');
        await db.delete('recurring_expenses');
        await db.delete('periods');
        await db.delete('categories');
        await _seed2026(db);
      } else {
        final now = DateTime.now().toIso8601String();
        for (final cat in SeedData2026.categories) {
          await db.insert(
            'categories',
            {'name': cat, 'usage_count': 0, 'created_at': now},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        await db.rawUpdate('''
          UPDATE periods
          SET locked_closing_cents = actual_balance_cents
          WHERE is_approved = 1 AND actual_balance_cents IS NOT NULL
        ''');
        await _recalculateAndPersistChainWithDb(db);
      }
    }

    if (oldVersion < 3) {
      final cols = await db.rawQuery('PRAGMA table_info(transactions)');
      final colNames = cols.map((r) => r['name'] as String).toSet();
      if (!colNames.contains('bean_kg')) {
        await db.execute('ALTER TABLE transactions ADD COLUMN bean_kg REAL');
      }
      if (!colNames.contains('bean_rate_cents')) {
        await db.execute('ALTER TABLE transactions ADD COLUMN bean_rate_cents INTEGER');
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
      await db.insert(
        'app_settings',
        {
          'key': 'cacao_bean_cost_cents',
          'value': kDefaultCacaoCostPerKgCents.toString(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await db.insert(
        'categories',
        {
          'name': kDefaultBeanPurchaseCategory,
          'usage_count': 0,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> _seed2026(Database db) async {
    final now = '2026-12-26T12:00:00Z';
    final catIds = <String, int>{};

    for (final cat in SeedData2026.categories) {
      final id = await db.insert('categories', {
        'name': cat,
        'usage_count': 0,
        'created_at': now,
      });
      catIds[cat] = id;
    }

    var recOrder = 1;
    for (final rec in SeedData2026.recurringExpenses) {
      await db.insert('recurring_expenses', {
        'category_id': catIds[rec.category],
        'category_name': rec.category,
        'amount_cents': rec.amountCents,
        'comment': null,
        'is_active': 1,
        'sort_order': recOrder++,
      });
    }

    final summaries = SeedData2026.buildInMemorySummaries();
    final usageCounts = <String, int>{};

    for (final summary in summaries) {
      final period = summary.period;
      final periodId = await db.insert('periods', {
        'name': period.name,
        'year': period.year,
        'sort_order': period.sortOrder,
        'opening_balance_cents': period.openingBalanceCents,
        'actual_balance_cents': period.actualBalanceCents,
        'is_approved': period.isApproved ? 1 : 0,
        'locked_closing_cents': period.lockedClosingCents,
        'approved_at': period.approvedAt,
        'created_at': period.createdAt,
      });

      for (final tx in summary.transactions) {
        await db.insert('transactions', {
          'period_id': periodId,
          'type': tx.type.dbValue,
          'category_id': catIds[tx.categoryName],
          'category_name': tx.categoryName,
          'amount_cents': tx.amountCents,
          'comment': tx.comment,
          'photo_path': tx.photoPath,
          'entry_date': tx.entryDate,
          'sort_order': tx.sortOrder,
          'created_at': tx.createdAt,
        });
        usageCounts[tx.categoryName] = (usageCounts[tx.categoryName] ?? 0) + 1;
      }
    }

    for (final entry in usageCounts.entries) {
      final id = catIds[entry.key];
      if (id != null) {
        await db.update(
          'categories',
          {'usage_count': entry.value},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
  }

  Future<List<LedgerPeriod>> getPeriods() async {
    final db = await database;
    final rows = await db.query('periods', orderBy: 'sort_order ASC, id ASC');
    return rows.map(LedgerPeriod.fromMap).toList();
  }

  Future<List<LedgerCategory>> getCategories() async {
    final db = await database;
    final rows = await db.query(
      'categories',
      orderBy: 'usage_count DESC, name COLLATE NOCASE ASC',
    );
    return rows.map(LedgerCategory.fromMap).toList();
  }

  Future<List<LedgerTransaction>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query('transactions', orderBy: 'sort_order ASC, id ASC');
    return rows.map(LedgerTransaction.fromMap).toList();
  }

  Future<List<RecurringExpense>> getRecurringExpenses() async {
    final db = await database;
    final rows = await db.query(
      'recurring_expenses',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(RecurringExpense.fromMap).toList();
  }

  Future<List<PeriodSummary>> loadPeriodSummaries() async {
    final periods = await getPeriods();
    final txs = await getAllTransactions();
    final txByPeriod = <int, List<LedgerTransaction>>{};
    for (final tx in txs) {
      txByPeriod.putIfAbsent(tx.periodId, () => []).add(tx);
    }
    return computePeriodChain(periods, txByPeriod);
  }

  /// Recomputes inherited opening balances across all periods and persists changes to SQLite.
  Future<void> recalculateAndPersistChain() async {
    final db = await database;
    await _recalculateAndPersistChainWithDb(db);
  }

  Future<void> _recalculateAndPersistChainWithDb(Database db) async {
    final periodRows = await db.query('periods', orderBy: 'sort_order ASC, id ASC');
    final periods = periodRows.map(LedgerPeriod.fromMap).toList();
    if (periods.isEmpty) return;

    final txRows = await db.query('transactions', orderBy: 'sort_order ASC, id ASC');
    final txs = txRows.map(LedgerTransaction.fromMap).toList();
    final txByPeriod = <int, List<LedgerTransaction>>{};
    for (final tx in txs) {
      txByPeriod.putIfAbsent(tx.periodId, () => []).add(tx);
    }
    final chain = computePeriodChain(periods, txByPeriod);
    final rawById = {for (final p in periods) p.id: p};

    final batch = db.batch();
    for (final summary in chain) {
      final raw = rawById[summary.period.id]!;
      if (raw.openingBalanceCents != summary.period.openingBalanceCents) {
        batch.update(
          'periods',
          {'opening_balance_cents': summary.period.openingBalanceCents},
          where: 'id = ?',
          whereArgs: [summary.period.id],
        );
      }
    }
    await batch.commit(noResult: true);
  }

  /// Returns an existing category (case-insensitive) or creates a new one.
  Future<LedgerCategory> ensureCategory(String rawName) async {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Название категории не может быть пустым');
    }
    final db = await database;
    final existing = await db.query(
      'categories',
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return LedgerCategory.fromMap(existing.first);
    }
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('categories', {
      'name': trimmed,
      'usage_count': 0,
      'created_at': now,
    });
    return LedgerCategory(id: id, name: trimmed, usageCount: 0, createdAt: now);
  }

  Future<void> renameCategory(int categoryId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Название категории не может быть пустым');
    }
    final db = await database;
    final duplicate = await db.query(
      'categories',
      where: 'LOWER(name) = LOWER(?) AND id != ?',
      whereArgs: [trimmed, categoryId],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw StateError('Категория «$trimmed» уже существует');
    }
    await db.transaction((txn) async {
      await txn.update(
        'categories',
        {'name': trimmed},
        where: 'id = ?',
        whereArgs: [categoryId],
      );
      await txn.update(
        'transactions',
        {'category_name': trimmed},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
      await txn.update(
        'recurring_expenses',
        {'category_name': trimmed},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
    });
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
  }

  Future<int> getCacaoBeanCostCents() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['cacao_bean_cost_cents'],
      limit: 1,
    );
    if (rows.isEmpty) return kDefaultCacaoCostPerKgCents;
    return int.tryParse(rows.first['value'] as String) ?? kDefaultCacaoCostPerKgCents;
  }

  Future<void> setCacaoBeanCostCents(int cents) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'cacao_bean_cost_cents', 'value': cents.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> createTransaction({
    required int periodId,
    required TransactionType type,
    required String categoryName,
    required int amountCents,
    String? comment,
    String? photoPath,
    String? entryDate,
    double? beanKg,
    int? beanRateCents,
  }) async {
    final db = await database;
    final category = await ensureCategory(categoryName);
    final maxRow = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), 0) AS m FROM transactions WHERE period_id = ? AND type = ?',
      [periodId, type.dbValue],
    );
    final nextOrder = ((maxRow.first['m'] as int?) ?? 0) + 1;
    final cleanedComment = (comment?.trim().isEmpty ?? true) ? null : comment!.trim();

    final id = await db.insert('transactions', {
      'period_id': periodId,
      'type': type.dbValue,
      'category_id': category.id,
      'category_name': category.name,
      'amount_cents': amountCents,
      'comment': cleanedComment,
      'photo_path': photoPath,
      'entry_date': entryDate,
      'sort_order': nextOrder,
      'created_at': DateTime.now().toIso8601String(),
      'bean_kg': beanKg,
      'bean_rate_cents': beanRateCents,
    });

    await db.rawUpdate(
      'UPDATE categories SET usage_count = usage_count + 1 WHERE id = ?',
      [category.id],
    );
    await recalculateAndPersistChain();
    return id;
  }

  Future<void> updateTransaction({
    required int id,
    required TransactionType type,
    required String categoryName,
    required int amountCents,
    String? comment,
    String? photoPath,
    String? entryDate,
    double? beanKg,
    int? beanRateCents,
  }) async {
    final db = await database;
    final category = await ensureCategory(categoryName);
    final cleanedComment = (comment?.trim().isEmpty ?? true) ? null : comment!.trim();

    await db.update(
      'transactions',
      {
        'type': type.dbValue,
        'category_id': category.id,
        'category_name': category.name,
        'amount_cents': amountCents,
        'comment': cleanedComment,
        'photo_path': photoPath,
        'entry_date': entryDate,
        'bean_kg': beanKg,
        'bean_rate_cents': beanRateCents,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    await recalculateAndPersistChain();
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    await recalculateAndPersistChain();
  }

  Future<void> updatePeriodActualBalance(int periodId, int? actualCents) async {
    final db = await database;
    await db.update(
      'periods',
      {'actual_balance_cents': actualCents},
      where: 'id = ?',
      whereArgs: [periodId],
    );
    await recalculateAndPersistChain();
  }

  Future<void> updateFirstPeriodOpeningBalance(int periodId, int openingCents) async {
    final db = await database;
    await db.update(
      'periods',
      {'opening_balance_cents': openingCents},
      where: 'id = ?',
      whereArgs: [periodId],
    );
    await recalculateAndPersistChain();
  }

  Future<void> renamePeriod(int periodId, String newName, int year) async {
    final db = await database;
    await db.update(
      'periods',
      {'name': newName.trim(), 'year': year},
      where: 'id = ?',
      whereArgs: [periodId],
    );
  }

  Future<void> approvePeriod(int periodId) async {
    final summaries = await loadPeriodSummaries();
    final target = summaries.firstWhere((s) => s.period.id == periodId);
    final closing = target.acceptedClosingCents;
    final db = await database;
    await db.update(
      'periods',
      {
        'is_approved': 1,
        'locked_closing_cents': closing,
        'approved_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [periodId],
    );
    await recalculateAndPersistChain();
  }

  Future<void> unapprovePeriod(int periodId) async {
    final db = await database;
    await db.update(
      'periods',
      {
        'is_approved': 0,
        'locked_closing_cents': null,
        'approved_at': null,
      },
      where: 'id = ?',
      whereArgs: [periodId],
    );
    await recalculateAndPersistChain();
  }

  Future<int> createPeriod({
    required String name,
    required int year,
    int? initialOpeningForEmptyCents,
    bool approvePrevious = false,
    bool applyRecurring = false,
    int recurringMultiplier = 1,
  }) async {
    final db = await database;
    final summaries = await loadPeriodSummaries();
    var openingCents = initialOpeningForEmptyCents ?? 0;
    var nextOrder = 1;

    if (summaries.isNotEmpty) {
      final prev = summaries.last;
      if (approvePrevious && !prev.period.isApproved) {
        await approvePeriod(prev.period.id);
      }
      final refreshed = await loadPeriodSummaries();
      final latestPrev = refreshed.last;
      openingCents = latestPrev.closingForChainCents;
      nextOrder = latestPrev.period.sortOrder + 1;
    }

    final newId = await db.insert('periods', {
      'name': name.trim(),
      'year': year,
      'sort_order': nextOrder,
      'opening_balance_cents': openingCents,
      'actual_balance_cents': null,
      'is_approved': 0,
      'locked_closing_cents': null,
      'approved_at': null,
      'created_at': DateTime.now().toIso8601String(),
    });

    if (applyRecurring && recurringMultiplier > 0) {
      final recs = (await getRecurringExpenses()).where((r) => r.isActive).toList();
      for (final rec in recs) {
        await createTransaction(
          periodId: newId,
          type: TransactionType.expense,
          categoryName: rec.categoryName,
          amountCents: rec.amountCents * recurringMultiplier,
          comment: recurringMultiplier > 1
              ? [
                  if (rec.comment != null && rec.comment!.isNotEmpty) rec.comment!,
                  '×$recurringMultiplier мес.',
                ].join(' ')
              : rec.comment,
        );
      }
    }

    await recalculateAndPersistChain();
    return newId;
  }

  Future<void> deletePeriod(int periodId) async {
    final db = await database;
    await db.delete('periods', where: 'id = ?', whereArgs: [periodId]);
    await recalculateAndPersistChain();
  }

  Future<int> addRecurringExpense({
    required String categoryName,
    required int amountCents,
    String? comment,
  }) async {
    final db = await database;
    final category = await ensureCategory(categoryName);
    final maxRow = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), 0) AS m FROM recurring_expenses',
    );
    final nextOrder = ((maxRow.first['m'] as int?) ?? 0) + 1;
    final cleanedComment = (comment?.trim().isEmpty ?? true) ? null : comment!.trim();

    return db.insert('recurring_expenses', {
      'category_id': category.id,
      'category_name': category.name,
      'amount_cents': amountCents,
      'comment': cleanedComment,
      'is_active': 1,
      'sort_order': nextOrder,
    });
  }

  Future<void> updateRecurringExpense({
    required int id,
    required String categoryName,
    required int amountCents,
    String? comment,
    required bool isActive,
  }) async {
    final db = await database;
    final category = await ensureCategory(categoryName);
    final cleanedComment = (comment?.trim().isEmpty ?? true) ? null : comment!.trim();

    await db.update(
      'recurring_expenses',
      {
        'category_id': category.id,
        'category_name': category.name,
        'amount_cents': amountCents,
        'comment': cleanedComment,
        'is_active': isActive ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteRecurringExpense(int id) async {
    final db = await database;
    await db.delete('recurring_expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> applyRecurringBatch({
    required int periodId,
    required List<({RecurringExpense item, int multiplier})> items,
  }) async {
    for (final entry in items) {
      if (entry.multiplier <= 0) continue;
      final commentParts = <String>[];
      if (entry.item.comment != null && entry.item.comment!.trim().isNotEmpty) {
        commentParts.add(entry.item.comment!.trim());
      }
      if (entry.multiplier > 1) {
        commentParts.add('×${entry.multiplier} мес.');
      }
      await createTransaction(
        periodId: periodId,
        type: TransactionType.expense,
        categoryName: entry.item.categoryName,
        amountCents: entry.item.amountCents * entry.multiplier,
        comment: commentParts.isEmpty ? null : commentParts.join(' '),
      );
    }
  }

  Future<String> exportBackupJson() async {
    final periods = await getPeriods();
    final categories = await getCategories();
    final transactions = await getAllTransactions();
    final recurring = await getRecurringExpenses();
    final beanCostCents = await getCacaoBeanCostCents();

    final payload = {
      'app': 'Ledger',
      'schema_version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': {
        'cacao_bean_cost_cents': beanCostCents,
      },
      'periods': periods.map((e) => e.toMap()).toList(),
      'categories': categories.map((e) => e.toMap()).toList(),
      'transactions': transactions.map((e) => e.toMap()).toList(),
      'recurring_expenses': recurring.map((e) => e.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Неверный формат файла резервной копии');
    }
    final periodsRaw = decoded['periods'];
    final categoriesRaw = decoded['categories'];
    final txRaw = decoded['transactions'];
    final recRaw = decoded['recurring_expenses'];
    if (periodsRaw is! List || categoriesRaw is! List || txRaw is! List || recRaw is! List) {
      throw const FormatException('В резервной копии отсутствуют нужные разделы');
    }
    final settingsRaw = decoded['settings'];

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('recurring_expenses');
      await txn.delete('periods');
      await txn.delete('categories');

      for (final item in categoriesRaw) {
        await txn.insert('categories', Map<String, Object?>.from(item as Map));
      }
      for (final item in periodsRaw) {
        await txn.insert('periods', Map<String, Object?>.from(item as Map));
      }
      for (final item in txRaw) {
        final txMap = Map<String, Object?>.from(item as Map);
        txMap.putIfAbsent('bean_kg', () => null);
        txMap.putIfAbsent('bean_rate_cents', () => null);
        await txn.insert('transactions', txMap);
      }
      for (final item in recRaw) {
        await txn.insert('recurring_expenses', Map<String, Object?>.from(item as Map));
      }
      if (settingsRaw is Map) {
        final cost = settingsRaw['cacao_bean_cost_cents'];
        if (cost is int && cost > 0) {
          await txn.insert(
            'app_settings',
            {'key': 'cacao_bean_cost_cents', 'value': cost.toString()},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
    await recalculateAndPersistChain();
  }
}
