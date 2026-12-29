import 'package:flutter/foundation.dart';

// Tolerant reads for maps loaded from local storage (KIN-67).
//
// Hive decodes every record while the app starts, so a cast that throws keeps
// the app from opening. These return null (or empty) for a value of the wrong
// type, and the model supplies its own default.

String? savedString(Object? value) => value is String ? value : null;

bool? savedBool(Object? value) => value is bool ? value : null;

/// Null for NaN and the infinities too: `toInt()` throws on them.
int? savedInt(Object? value) =>
    value is num && value.isFinite ? value.toInt() : null;

List<Object?> savedList(Object? value) => value is List ? value : const [];

Map<Object?, Object?> savedMap(Object? value) =>
    value is Map ? value : const {};

/// [map] as a model's field map, without entries whose key is not a String.
Map<String, dynamic> savedFields(Map<Object?, Object?> map) => {
  for (final MapEntry(:key, :value) in map.entries)
    if (key is String) key: value,
};

/// Deep equality of two saved values. Map keys can come in any order, as they
/// do from the server.
bool sameSaved(Object? a, Object? b) => switch ((a, b)) {
  (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
    a.length == b.length &&
        a.keys.every((key) => b.containsKey(key) && sameSaved(a[key], b[key])),
  (final List<Object?> a, final List<Object?> b) => listEquals(a, b),
  _ => a == b,
};
