import '../../domain/models/allergy_models.dart';
import 'backend_client.dart';

class LabelCorrectionService {
  const LabelCorrectionService(this._client);

  final BackendClient _client;
  static const _path = '/v1/label-corrections';

  Future<bool> isAvailable(String locale) async {
    final reply = await _client.request('GET', _path, locale: locale);
    return reply is Map<String, Object?> && reply['available'] == true;
  }

  Future<List<IngredientCorrection>> check(String text, String locale) async {
    final reply = await _client.request(
      'POST',
      _path,
      locale: locale,
      body: {'text': text},
    );
    if (reply is! List || reply.length > 8) {
      throw const FormatException('Invalid label suggestions');
    }
    return reply
        .cast<Map<String, Object?>>()
        .map(IngredientCorrection.fromJson)
        .toList(growable: false);
  }
}
