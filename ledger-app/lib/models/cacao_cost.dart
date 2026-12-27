const int kDefaultCacaoCostPerKgCents = 1987; // $19,87 / кг
const String kDefaultBeanPurchaseCategory = 'Покупка сухих какао-бобов';

class CacaoCostShare {
  const CacaoCostShare({
    required this.label,
    required this.percent,
    this.isMargin = false,
  });

  final String label;
  final double percent;
  final bool isMargin;
}

/// Official cost breakdown percentages specified by the user.
/// Note: 16.78 + 18.88 + 12.84 + 1.17 + 50.34 = 100.01 (rounding in source).
/// Dollar amounts normalize against the sum and assign the exact cent residual
/// to `Маржа` so the 5 items always sum to the exact total.
const List<CacaoCostShare> kCacaoCostStructure = [
  CacaoCostShare(label: 'Зарплата', percent: 16.78),
  CacaoCostShare(
    label: 'Электричество, обслуживание и амортизация',
    percent: 18.88,
  ),
  CacaoCostShare(label: 'Аренда, интернет, вода', percent: 12.84),
  CacaoCostShare(label: 'Упаковка', percent: 1.17),
  CacaoCostShare(label: 'Маржа', percent: 50.34, isMargin: true),
];

class CacaoCostBreakdownItem {
  const CacaoCostBreakdownItem({
    required this.label,
    required this.percent,
    required this.amountCents,
    required this.isMargin,
  });

  final String label;
  final double percent;
  final int amountCents;
  final bool isMargin;
}

int computeBeanIncomeCents(double kg, int ratePerKgCents) {
  return (kg * ratePerKgCents).round();
}

List<CacaoCostBreakdownItem> computeCacaoCostBreakdown(int totalCents) {
  final totalPct = kCacaoCostStructure.fold<double>(0.0, (a, e) => a + e.percent);
  final items = <CacaoCostBreakdownItem>[];
  var allocated = 0;

  for (var i = 0; i < kCacaoCostStructure.length; i++) {
    final share = kCacaoCostStructure[i];
    final isLast = i == kCacaoCostStructure.length - 1;
    final cents = isLast
        ? (totalCents - allocated)
        : (totalCents * share.percent / totalPct).round();
    allocated += cents;
    items.add(
      CacaoCostBreakdownItem(
        label: share.label,
        percent: share.percent,
        amountCents: cents,
        isMargin: share.isMargin,
      ),
    );
  }
  return items;
}

String formatPercentRu(double percent) {
  return '${percent.toStringAsFixed(2).replaceAll('.', ',')}%';
}

String formatKgRu(double kg, {bool withUnit = true}) {
  // Format with up to 3 decimals, trimming trailing zeroes
  var s = kg.toStringAsFixed(3);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
  s = s.replaceAll('.', ',');
  return withUnit ? '$s кг' : s;
}

double? parseKg(String raw) {
  var s = raw
      .trim()
      .toLowerCase()
      .replaceAll('кг', '')
      .replaceAll('kg', '')
      .replaceAll('\u00A0', '')
      .replaceAll(' ', '')
      .replaceAll(',', '.');
  if (s.isEmpty) return null;
  final value = double.tryParse(s);
  if (value == null || value.isNaN || value.isInfinite || value <= 0) {
    return null;
  }
  return value;
}
