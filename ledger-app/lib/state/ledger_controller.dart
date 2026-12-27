import 'package:flutter/foundation.dart';

import '../models/cacao_cost.dart';
import '../models/ledger_models.dart';
import '../services/database_service.dart';
import '../services/photo_service.dart';
import '../services/update_service.dart';

class LedgerController extends ChangeNotifier {
  LedgerController({
    DatabaseService? db,
    PhotoService? photoService,
    UpdateService? updateService,
  })  : _db = db ?? DatabaseService.instance,
        _photoService = photoService ?? PhotoService(),
        _updateService = updateService ?? UpdateService();

  final DatabaseService _db;
  final PhotoService _photoService;
  final UpdateService _updateService;

  bool isLoading = true;
  String? errorMessage;

  List<PeriodSummary> summaries = [];
  List<LedgerCategory> categories = [];
  List<RecurringExpense> recurringExpenses = [];
  int? selectedPeriodId;
  int cacaoBeanCostCents = kDefaultCacaoCostPerKgCents;

  AppVersionInfo currentVersion = AppVersionInfo.fallback;
  RemoteUpdateInfo? availableUpdate;
  bool checkingUpdate = false;
  bool updateBannerDismissed = false;

  UpdateService get updateService => _updateService;

  PeriodSummary? get selectedSummary {
    if (summaries.isEmpty) return null;
    if (selectedPeriodId != null) {
      for (final s in summaries) {
        if (s.period.id == selectedPeriodId) return s;
      }
    }
    return summaries.last;
  }

  List<int> get availableYears {
    final years = summaries.map((s) => s.period.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    return years.isEmpty ? [DateTime.now().year] : years;
  }

  List<PeriodSummary> summariesForYear(int year) =>
      summaries.where((s) => s.period.year == year).toList();

  Future<void> init() async {
    currentVersion = await _updateService.getCurrentVersion();
    await reload(selectLatestIfUnset: true);
    checkForUpdateSilently();
  }

  Future<void> checkForUpdateSilently() async {
    if (checkingUpdate) return;
    try {
      checkingUpdate = true;
      final found = await _updateService.checkForUpdate(currentVersion: currentVersion);
      if (found != null) {
        availableUpdate = found;
        updateBannerDismissed = false;
      }
    } catch (_) {
      // Never disturb offline startup
    } finally {
      checkingUpdate = false;
      notifyListeners();
    }
  }

  /// Manual check returning found update (or null if up to date). Throws on network error.
  Future<RemoteUpdateInfo?> checkForUpdateManual() async {
    checkingUpdate = true;
    notifyListeners();
    try {
      final found = await _updateService.checkForUpdate(currentVersion: currentVersion);
      availableUpdate = found;
      if (found != null) {
        updateBannerDismissed = false;
      }
      return found;
    } finally {
      checkingUpdate = false;
      notifyListeners();
    }
  }

  void dismissUpdateBanner() {
    updateBannerDismissed = true;
    notifyListeners();
  }

  Future<void> reload({bool selectLatestIfUnset = false}) async {
    try {
      errorMessage = null;
      final loadedSummaries = await _db.loadPeriodSummaries();
      final loadedCategories = await _db.getCategories();
      final loadedRecurring = await _db.getRecurringExpenses();
      final loadedBeanCost = await _db.getCacaoBeanCostCents();

      summaries = loadedSummaries;
      categories = loadedCategories;
      recurringExpenses = loadedRecurring;
      cacaoBeanCostCents = loadedBeanCost;

      if (summaries.isEmpty) {
        selectedPeriodId = null;
      } else if (selectLatestIfUnset ||
          selectedPeriodId == null ||
          !summaries.any((s) => s.period.id == selectedPeriodId)) {
        selectedPeriodId = summaries.last.period.id;
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setCacaoBeanCostCents(int cents) async {
    await _db.setCacaoBeanCostCents(cents);
    cacaoBeanCostCents = cents;
    notifyListeners();
  }

  void selectPeriod(int periodId) {
    if (selectedPeriodId == periodId) return;
    selectedPeriodId = periodId;
    notifyListeners();
  }

  Future<LedgerCategory> ensureCategory(String name) async {
    final cat = await _db.ensureCategory(name);
    categories = await _db.getCategories();
    notifyListeners();
    return cat;
  }

  Future<void> renameCategory(int id, String name) async {
    await _db.renameCategory(id, name);
    await reload();
  }

  Future<void> deleteCategory(int id) async {
    await _db.deleteCategory(id);
    await reload();
  }

  Future<void> addTransaction({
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
    await _db.createTransaction(
      periodId: periodId,
      type: type,
      categoryName: categoryName,
      amountCents: amountCents,
      comment: comment,
      photoPath: photoPath,
      entryDate: entryDate,
      beanKg: beanKg,
      beanRateCents: beanRateCents,
    );
    await reload();
  }

  Future<void> updateTransaction({
    required LedgerTransaction original,
    required TransactionType type,
    required String categoryName,
    required int amountCents,
    String? comment,
    String? photoPath,
    String? entryDate,
    double? beanKg,
    int? beanRateCents,
  }) async {
    if (original.photoPath != null && original.photoPath != photoPath) {
      await _photoService.deletePhotoFile(original.photoPath);
    }
    await _db.updateTransaction(
      id: original.id,
      type: type,
      categoryName: categoryName,
      amountCents: amountCents,
      comment: comment,
      photoPath: photoPath,
      entryDate: entryDate,
      beanKg: beanKg,
      beanRateCents: beanRateCents,
    );
    await reload();
  }

  Future<void> deleteTransaction(LedgerTransaction tx) async {
    if (tx.photoPath != null) {
      await _photoService.deletePhotoFile(tx.photoPath);
    }
    await _db.deleteTransaction(tx.id);
    await reload();
  }

  Future<void> setActualBalance(int periodId, int? actualCents) async {
    await _db.updatePeriodActualBalance(periodId, actualCents);
    await reload();
  }

  Future<void> setFirstPeriodOpeningBalance(int periodId, int openingCents) async {
    await _db.updateFirstPeriodOpeningBalance(periodId, openingCents);
    await reload();
  }

  Future<void> approvePeriod(int periodId) async {
    await _db.approvePeriod(periodId);
    await reload();
  }

  Future<void> unapprovePeriod(int periodId) async {
    await _db.unapprovePeriod(periodId);
    await reload();
  }

  Future<void> renamePeriod(int periodId, String newName, int year) async {
    await _db.renamePeriod(periodId, newName, year);
    await reload();
  }

  Future<int> createPeriod({
    required String name,
    required int year,
    int? initialOpeningForEmptyCents,
    bool approvePrevious = false,
    bool applyRecurring = false,
    int recurringMultiplier = 1,
  }) async {
    final newId = await _db.createPeriod(
      name: name,
      year: year,
      initialOpeningForEmptyCents: initialOpeningForEmptyCents,
      approvePrevious: approvePrevious,
      applyRecurring: applyRecurring,
      recurringMultiplier: recurringMultiplier,
    );
    selectedPeriodId = newId;
    await reload();
    return newId;
  }

  Future<void> deletePeriod(int periodId) async {
    final target = summaries.where((s) => s.period.id == periodId).firstOrNull;
    if (target != null) {
      for (final tx in target.transactions) {
        if (tx.photoPath != null) {
          await _photoService.deletePhotoFile(tx.photoPath);
        }
      }
    }
    await _db.deletePeriod(periodId);
    await reload(selectLatestIfUnset: true);
  }

  Future<void> addRecurring({
    required String categoryName,
    required int amountCents,
    String? comment,
  }) async {
    await _db.addRecurringExpense(
      categoryName: categoryName,
      amountCents: amountCents,
      comment: comment,
    );
    await reload();
  }

  Future<void> updateRecurring({
    required int id,
    required String categoryName,
    required int amountCents,
    String? comment,
    required bool isActive,
  }) async {
    await _db.updateRecurringExpense(
      id: id,
      categoryName: categoryName,
      amountCents: amountCents,
      comment: comment,
      isActive: isActive,
    );
    await reload();
  }

  Future<void> deleteRecurring(int id) async {
    await _db.deleteRecurringExpense(id);
    await reload();
  }

  Future<void> applyRecurringBatch({
    required int periodId,
    required List<({RecurringExpense item, int multiplier})> items,
  }) async {
    await _db.applyRecurringBatch(periodId: periodId, items: items);
    await reload();
  }

  Future<String> exportBackupJson() => _db.exportBackupJson();

  Future<void> importBackupJson(String jsonString) async {
    await _db.importBackupJson(jsonString);
    await reload(selectLatestIfUnset: true);
  }
}
