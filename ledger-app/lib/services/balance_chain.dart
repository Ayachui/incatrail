import '../models/ledger_models.dart';

/// Pure balance-chain computation following Excel continuity rules:
/// - The very first period uses its stored opening balance (locked once that period is approved).
/// - Every subsequent period inherits the previous period's closing balance WITH any accepted
///   discrepancy absorbed (`calculated + difference = actual`, falling back to `calculated` when
///   actual balance is not entered).
/// - Once a period is approved, its `lockedClosingCents` is fixed and the next period's opening
///   balance is marked as `openingIsLocked = true`.
List<PeriodSummary> computePeriodChain(
  List<LedgerPeriod> orderedPeriods,
  Map<int, List<LedgerTransaction>> txByPeriod,
) {
  final result = <PeriodSummary>[];
  final sorted = [...orderedPeriods]
    ..sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      return orderCmp != 0 ? orderCmp : a.id.compareTo(b.id);
    });

  int? prevClosing;
  bool prevApproved = false;
  String? prevName;
  int? prevDiscrepancy;

  for (var i = 0; i < sorted.length; i++) {
    final raw = sorted[i];
    final txs = txByPeriod[raw.id] ?? const <LedgerTransaction>[];

    final effectiveOpening = i == 0 ? raw.openingBalanceCents : prevClosing!;
    final openingLocked = i == 0 ? raw.isApproved : prevApproved;

    final effectivePeriod = raw.openingBalanceCents == effectiveOpening
        ? raw
        : raw.copyWith(openingBalanceCents: effectiveOpening);

    final summary = PeriodSummary(
      period: effectivePeriod,
      transactions: txs,
      openingIsLocked: openingLocked,
      previousPeriodName: prevName,
      previousDiscrepancyCents: prevDiscrepancy,
    );
    result.add(summary);

    prevClosing = summary.closingForChainCents;
    prevApproved = effectivePeriod.isApproved;
    prevName = effectivePeriod.name;
    prevDiscrepancy = summary.differenceCents;
  }

  return result;
}
