import 'package:intl/intl.dart';

const currencySymbols = <String, String>{
  'INR': '₹',
  'USD': '\$',
  'EUR': '€',
  'GBP': '£',
  'AED': 'د.إ',
  'SGD': 'S\$',
};

String currencySymbol(String code) => currencySymbols[code] ?? code;

String _localeFor(String code) => code == 'INR' ? 'en_IN' : 'en_US';

/// Formats integer minor units. `₹1,84,470` in India, `$1,844.70` elsewhere.
String money(
  int cents, {
  String currency = 'INR',
  bool showDecimals = false,
  bool compact = false,
}) {
  final amount = cents / 100;
  final digits = showDecimals || cents % 100 != 0 ? 2 : 0;
  final locale = _localeFor(currency);
  if (compact && amount.abs() >= 100000) {
    final format = NumberFormat.compactCurrency(
      locale: locale,
      symbol: currencySymbol(currency),
      decimalDigits: 1,
    );
    return format.format(amount);
  }
  return NumberFormat.currency(
    locale: locale,
    symbol: currencySymbol(currency),
    decimalDigits: digits,
  ).format(amount);
}

String moneyAbs(
  int cents, {
  String currency = 'INR',
  bool showDecimals = false,
  bool compact = false,
}) {
  return money(
    cents.abs(),
    currency: currency,
    showDecimals: showDecimals,
    compact: compact,
  );
}

String signedMoney(
  int cents, {
  String currency = 'INR',
  bool compact = false,
}) {
  if (cents == 0) return money(0, currency: currency, compact: compact);
  final sign = cents > 0 ? '+' : '−';
  return '$sign${moneyAbs(cents, currency: currency, compact: compact)}';
}

String balanceLabel(int cents, {String currency = 'INR'}) {
  if (cents == 0) return 'Settled up';
  if (cents > 0) {
    return 'You are owed ${moneyAbs(cents, currency: currency)}';
  }
  return 'You owe ${moneyAbs(cents, currency: currency)}';
}

/// Parses a user-typed amount ("1,240.50") into minor units.
int? parseAmountToCents(String raw) {
  final cleaned = raw.replaceAll(',', '').replaceAll('₹', '').trim();
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value < 0) return null;
  return (value * 100).round();
}

String _leadingRunes(String text, int count) {
  final runes = text.runes.take(count).toList();
  return String.fromCharCodes(runes).toUpperCase();
}

String initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return _leadingRunes(parts.first, 2);
  return '${_leadingRunes(parts.first, 1)}${_leadingRunes(parts.last, 1)}';
}

String firstName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'there';
  return trimmed.split(RegExp(r'\s+')).first;
}

String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date.toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('d MMM').format(date.toLocal());
}

String dayLabel(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return DateFormat('EEEE').format(local);
  return DateFormat('d MMM yyyy').format(local);
}

String shortDate(DateTime date) => DateFormat('d MMM').format(date.toLocal());

String greetingFor(DateTime time) {
  final hour = time.hour;
  if (hour < 5) return 'Late night,';
  if (hour < 12) return 'Good morning,';
  if (hour < 17) return 'Good afternoon,';
  if (hour < 21) return 'Good evening,';
  return 'Good night,';
}

/// Strip leading zeros / trailing "." while preserving a decimal point.
String sanitizeAmountInput(String value) {
  var text = value.replaceAll(RegExp(r'[^0-9.]'), '');
  final firstDot = text.indexOf('.');
  if (firstDot != -1) {
    final before = text.substring(0, firstDot + 1);
    final after = text.substring(firstDot + 1).replaceAll('.', '');
    text = '$before$after';
    if (text.length - firstDot - 1 > 2) {
      text = text.substring(0, firstDot + 3);
    }
  }
  if (text.startsWith('.')) text = '0$text';
  return text;
}
