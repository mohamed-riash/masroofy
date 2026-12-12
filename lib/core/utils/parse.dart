import 'package:cloud_firestore/cloud_firestore.dart';

/// Lenient readers for Firestore / JSON values. Old documents stored numbers
/// as int or double and dates as ISO strings, newer ones may use Timestamps.
///
/// Non-finite numbers (Infinity / NaN, which Firestore can store) read as
/// [fallback]: they would crash formatting, charts and `toInt()`.
double readDouble(Object? value, [double fallback = 0]) {
  final v = switch (value) {
    num n => n.toDouble(),
    String s => double.tryParse(s),
    _ => null,
  };
  return v == null || !v.isFinite ? fallback : v;
}

int readInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.isFinite ? value.toInt() : fallback;
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool readBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value == 'true';
  return fallback;
}

String readString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

String? readStringOrNull(Object? value) {
  if (value == null) return null;
  final s = value.toString();
  return s.isEmpty ? null : s;
}

DateTime? readDate(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value);
  return null;
}

List<int> readIntList(Object? value) {
  if (value is Iterable) {
    return value.whereType<num>().map((e) => e.toInt()).toList();
  }
  return const [];
}

String writeDate(DateTime date) => date.toIso8601String();
