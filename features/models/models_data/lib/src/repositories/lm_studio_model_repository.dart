import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

import '../mappers/lm_studio_model_mapper.dart';

/// The LM Studio implementation of [ModelRepository].
///
/// It lists models only. LM Studio has no pull or delete endpoint Alpaca
/// uses, so those methods throw [UnsupportedError]; [capabilities] says so.
class LmStudioModelRepository implements ModelRepository {
  LmStudioModelRepository(this._client);

  final LmStudioClient _client;

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: false,
    canDelete: false,
    canManageLoad: false,
  );

  @override
  Future<List<OllamaModel>> listModels() async {
    final dtos = await _client.listModels();
    const mapper = LmStudioModelMapper();
    return [for (final dto in dtos) mapper.fromDto(dto)];
  }

  @override
  Stream<PullProgress> pullModel(String name) {
    throw UnsupportedError('LM Studio does not support pulling models.');
  }

  @override
  Future<void> deleteModel(String name) {
    throw UnsupportedError('LM Studio does not support deleting models.');
  }
}
