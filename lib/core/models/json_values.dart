/// Small, strict converters from PostgREST JSON values.
library;

String jsonText(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final s = value.toString();
  return s.isEmpty ? fallback : s;
}

double? jsonDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value == null) return null;
  return double.tryParse(value.toString());
}

DateTime? jsonDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

/// Reads `row[relation][field]` from an embedded PostgREST relation.
String jsonNested(Map<String, dynamic> row, String relation, String field) {
  final nested = row[relation];
  if (nested is Map) return jsonText(nested[field]);
  return '';
}

/// A positive rupee amount typed by a user (`1,50,000` or `₹ 2500.50`), or
/// null when it is not valid. Invalid input is never replaced by zero.
double? parseAmount(String input) {
  final cleaned = input.replaceAll(RegExp(r'[,\s₹]'), '');
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final value = double.parse(cleaned);
  return value > 0 ? value : null;
}

/// `pending_approval` → `Pending Approval`.
String titleCaseStatus(String raw) => raw
    .replaceAll(RegExp(r'[_\-]+'), ' ')
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');

/// `yyyy-MM-dd`, or [fallback] when there is no date.
String formatDate(DateTime? date, [String fallback = 'Not set']) {
  if (date == null) return fallback;
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

/// Local `yyyy-MM-dd HH:mm`, or [fallback] when there is no timestamp.
String formatDateTime(DateTime? date, [String fallback = '—']) {
  if (date == null) return fallback;
  final local = date.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '${formatDate(local)} $h:$min';
}

/// Indian-grouped rupee amount, e.g. `₹12,40,000.00`.
String formatInr(double amount) {
  final negative = amount < 0;
  final fixed = amount.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  var whole = parts.first;
  if (whole.length > 3) {
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    whole = '${groups.join(',')},$last3';
  }
  return '${negative ? '-' : ''}₹$whole.${parts.last}';
}
