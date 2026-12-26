const List<String> kRussianMonths = [
  'январь',
  'февраль',
  'март',
  'апрель',
  'май',
  'июнь',
  'июль',
  'август',
  'сентябрь',
  'октябрь',
  'ноябрь',
  'декабрь',
];

const List<String> kRussianMonthsGenitive = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('\u00A0');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Formats integer cents as USD with non-breaking space thousands separator
/// and comma decimal separator, e.g. `177750` -> `\$1 777,50`.
String formatUsd(int cents, {bool showPlus = false}) {
  final isNegative = cents < 0;
  final abs = cents.abs();
  final dollars = abs ~/ 100;
  final rem = (abs % 100).toString().padLeft(2, '0');
  final formatted = '${_groupThousands(dollars.toString())},$rem';
  if (isNegative) {
    return '-\$$formatted';
  }
  if (showPlus && cents > 0) {
    return '+\$$formatted';
  }
  return '\$$formatted';
}

/// Formats integer cents without currency sign for inputs and summaries,
/// e.g. `177750` -> `1 777,50`.
String formatPlainAmount(int cents, {bool forInput = false}) {
  final isNegative = cents < 0;
  final abs = cents.abs();
  final dollars = abs ~/ 100;
  final rem = (abs % 100).toString().padLeft(2, '0');
  final dStr = forInput ? dollars.toString() : _groupThousands(dollars.toString());
  return '${isNegative ? '-' : ''}$dStr,$rem';
}

/// Parses a USD input string into integer cents.
/// Accepts `,` or `.` as decimal separator, ignores `$`, spaces, and NBSP.
/// Returns `null` if empty or invalid.
int? parseUsdToCents(String raw, {bool allowNegative = false}) {
  var s = raw
      .trim()
      .replaceAll('\$', '')
      .replaceAll('USD', '')
      .replaceAll('usd', '')
      .replaceAll('\u00A0', '')
      .replaceAll(' ', '')
      .replaceAll('\u2212', '-');
  if (s.isEmpty) return null;

  // Determine decimal separator if both '.' and ',' are present.
  if (s.contains(',') && s.contains('.')) {
    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');
    if (lastComma > lastDot) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
  } else {
    s = s.replaceAll(',', '.');
  }

  final isNegative = s.startsWith('-');
  if (isNegative && !allowNegative) return null;

  final value = double.tryParse(s);
  if (value == null || value.isNaN || value.isInfinite) return null;
  final cents = (value * 100).round();
  if (!allowNegative && cents < 0) return null;
  return cents;
}

/// Formats ISO date string (`YYYY-MM-DD` or full ISO-8601) as `DD.MM.YYYY`.
String formatDateRu(String? isoDate) {
  if (isoDate == null || isoDate.trim().isEmpty) return '';
  final dt = DateTime.tryParse(isoDate.trim());
  if (dt == null) return isoDate;
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final y = dt.year.toString().padLeft(4, '0');
  return '$d.$m.$y';
}

/// Formats a DateTime as `YYYY-MM-DD` for database storage.
String toIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Formats a DateTime as `DD.MM.YYYY HH:mm`.
String formatDateTimeRu(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final y = dt.year.toString().padLeft(4, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$d.$m.$y $h:$min';
}

/// Formats file size in bytes into human-readable Russian string.
String formatFileSizeRu(int bytes) {
  if (bytes < 1024) return '$bytes Б';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(0)} КБ';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(1).replaceAll('.', ',')} МБ';
}

/// Suggests the next period name and year based on the latest existing period.
({String name, int year}) suggestNextPeriod(String? latestName, int? latestYear) {
  final fallbackYear = latestYear ?? DateTime.now().year;
  if (latestName == null || latestName.trim().isEmpty) {
    final now = DateTime.now();
    return (
      name: '${kRussianMonths[now.month - 1]} ${(now.year % 100).toString().padLeft(2, '0')}',
      year: now.year,
    );
  }
  final lower = latestName.toLowerCase();
  int lastMonthIdx = -1;
  for (var i = 0; i < kRussianMonths.length; i++) {
    if (lower.contains(kRussianMonths[i])) {
      lastMonthIdx = i;
    }
  }
  if (lastMonthIdx == -1) {
    return (
      name: 'новый период ${fallbackYear % 100}',
      year: fallbackYear,
    );
  }
  var nextMonthIdx = lastMonthIdx + 1;
  var nextYear = fallbackYear;
  if (nextMonthIdx >= 12) {
    nextMonthIdx = 0;
    nextYear += 1;
  }
  return (
    name: '${kRussianMonths[nextMonthIdx]} ${(nextYear % 100).toString().padLeft(2, '0')}',
    year: nextYear,
  );
}

/// Extracts a safe filename slug preserving Cyrillic and Latin characters.
String sanitizeFileName(String input) {
  final cleaned = input
      .trim()
      .replaceAll(RegExp(r'[^\wа-яА-ЯёЁ-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return cleaned.isEmpty ? 'report' : cleaned;
}

/// Sanitizes Excel worksheet names (<= 31 chars, no []:*?/\).
String sanitizeSheetName(String input, Set<String> usedNames) {
  var base = input.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
  if (base.isEmpty) base = 'Период';
  if (base.length > 31) base = base.substring(0, 31).trim();
  var candidate = base;
  var counter = 2;
  while (usedNames.contains(candidate.toLowerCase())) {
    final suffix = ' ($counter)';
    final maxBase = 31 - suffix.length;
    candidate = '${base.length > maxBase ? base.substring(0, maxBase).trim() : base}$suffix';
    counter++;
  }
  usedNames.add(candidate.toLowerCase());
  return candidate;
}
