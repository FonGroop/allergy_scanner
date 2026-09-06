import 'package:cloud_firestore/cloud_firestore.dart';

Map<String, Object?> firestoreJson(Map<String, dynamic> value) =>
    value.map((key, item) => MapEntry(key, _convert(item)));

Object? _convert(Object? value) {
  if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
  if (value is Map<String, dynamic>) return firestoreJson(value);
  if (value is List) return value.map(_convert).toList(growable: false);
  return value;
}
