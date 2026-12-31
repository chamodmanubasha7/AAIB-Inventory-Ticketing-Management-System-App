import 'package:intl/intl.dart';

/// "in_progress" -> "In Progress", like the website
String label(Object? value) {
  final text = (value ?? '').toString();
  return text.isEmpty ? '–' : text.replaceAll('_', ' ').replaceAllMapped(RegExp(r'(^|\s)\S'), (m) => m[0]!.toUpperCase());
}

/// The server sends times of Sri Lanka without a zone; they are shown as they are, wherever the phone is.
DateTime? _parse(Object? value) => DateTime.tryParse('${value ?? ''}');

String date(Object? value) {
  final d = _parse(value);
  return d == null ? '–' : DateFormat('dd MMM y').format(d);
}

String dateTime(Object? value) {
  final d = _parse(value);
  return d == null ? '–' : DateFormat('dd MMM y, HH:mm').format(d);
}

String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// The clock of the server (Sri Lanka, UTC+5:30 the whole year), wherever the phone is
DateTime serverNow() {
  final n = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime(n.year, n.month, n.day, n.hour, n.minute, n.second);
}

String monthName(DateTime d) => DateFormat('MMMM yyyy').format(d);
String today() => isoDate(serverNow());
String nowText() => DateFormat('yyyy-MM-dd HH:mm:ss').format(serverNow());

/// Time since a moment in words, e.g. "3 days"
String age(Object? from, [Object? to]) {
  final a = _parse(from);
  if (a == null) return '–';
  final minutes = (_parse(to) ?? serverNow()).difference(a).inMinutes.clamp(0, 1 << 40);
  final (n, unit) = minutes < 60 ? (minutes, 'minute') : minutes < 1440 ? (minutes ~/ 60, 'hour') : (minutes ~/ 1440, 'day');
  return '$n $unit${n == 1 ? '' : 's'}';
}

double toNumber(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

/// 1234.5 -> "1,235", or with two decimals "1,234.50"
String number(Object? v, [int decimals = 0]) => (NumberFormat.decimalPattern('en_US')
      ..minimumFractionDigits = decimals
      ..maximumFractionDigits = decimals)
    .format(toNumber(v));

/// "4.00" -> "4", "2.50" -> "2.5"
String plainNumber(Object? v) {
  final n = toNumber(v);
  return n == n.roundToDouble() ? n.toStringAsFixed(0) : '$n';
}

String fileSize(Object? bytes) {
  final n = toNumber(bytes);
  return n >= 1048576 ? '${(n / 104857.6).round() / 10} MB' : '${(n / 1024).round().clamp(1, 1 << 40)} KB';
}

String cut(Object? text, int length) {
  final t = '${text ?? ''}'.runes.toList();
  return t.length > length ? '${String.fromCharCodes(t.take(length - 1))}…' : String.fromCharCodes(t);
}

/// Values of a report column
String formatValue(Object? value, String format) {
  if (value == null || value == '') return '–';
  return switch (format) {
    'date' => date(value),
    'datetime' => dateTime(value),
    'money' => number(value, 2),
    'number' => number(value),
    'decimal' => number(value, 1),
    'label' => label(value),
    _ => '$value',
  };
}
