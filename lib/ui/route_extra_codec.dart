import 'dart:convert';

import '../domain/models/allergy_models.dart';

/// Preserves result types when navigation refreshes or restores route state.
class RouteExtraCodec extends Codec<Object?, Object?> {
  const RouteExtraCodec();

  @override
  Converter<Object?, Object?> get encoder => const _RouteExtraEncoder();

  @override
  Converter<Object?, Object?> get decoder => const _RouteExtraDecoder();
}

class _RouteExtraEncoder extends Converter<Object?, Object?> {
  const _RouteExtraEncoder();

  @override
  Object? convert(Object? input) => switch (input) {
    null => null,
    // JSON also serializes the result's nested Freezed models and dates.
    ScanResult result => <Object?>['scan-result-v1', jsonEncode(result)],
    _ => throw const FormatException('Unsupported route extra type'),
  };
}

class _RouteExtraDecoder extends Converter<Object?, Object?> {
  const _RouteExtraDecoder();

  @override
  Object? convert(Object? input) => switch (input) {
    null => null,
    ['scan-result-v1', final String value] => ScanResult.fromJson(
      jsonDecode(value) as Map<String, Object?>,
    ),
    _ => throw const FormatException('Unsupported encoded route extra'),
  };
}
