import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

import '../mappers/lm_studio_model_mapper.dart';

/// The LM Studio implementation of [ModelRepository].
///
/// It lists, loads and unloads models. LM Studio has no pull or delete
/// endpoint Alpaca uses, so those methods throw [UnsupportedError];
/// [capabilities] says so.
class LmStudioModelRepository implements ModelRepository {
  LmStudioModelRepository(this._client);

  final LmStudioClient _client;

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: false,
    canDelete: false,
    canManageLoad: true,
  );

  static const _mapper = LmStudioModelMapper();

  @override
  Future<List<OllamaModel>> listModels() async {
    final dtos = await _client.listModels();
    return [for (final dto in dtos) _mapper.fromDto(dto)];
  }

  /// The load response only echoes its config when asked to, so the context
  /// length comes from a re-list, which shows what the server really holds.
  @override
  Future<ModelInstance> loadModel(String name, int contextLength) async {
    final response = await _client.loadModel(
      name,
      contextLength: contextLength,
    );
    final instanceId = response.instanceId;
    final models = await listModels();
    final instances = [for (final model in models) ...model.instances];
    final listed = instances.where((instance) => instance.id == instanceId);
    return ModelInstance(
      id: instanceId,
      contextLength: listed.firstOrNull?.contextLength,
    );
  }

  @override
  Future<void> unloadModel(String instanceId) async {
    await _client.unloadModel(instanceId);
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
