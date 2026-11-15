import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';

import '../mappers/model_mapper.dart';

/// Concrete implementation of [ModelRepository] that delegates to [OllamaClient].
class ModelRepositoryImpl implements ModelRepository {
  final OllamaClient _client;

  ModelRepositoryImpl(this._client);

  @override
  ModelCapabilities get capabilities => const ModelCapabilities(
    canPull: true,
    canDelete: true,
    canManageLoad: false,
  );

  @override
  Future<List<OllamaModel>> listModels() async {
    final List<OllamaModelDto> dtos = await _client.listModels();
    return dtos.map(ModelMapper.modelFromDto).toList();
  }

  @override
  Stream<PullProgress> pullModel(String name) {
    return _client.pullModel(name).map(ModelMapper.pullFromDto);
  }

  /// Ollama pulls straight from Hugging Face with an `hf.co/{repo}:{quant}`
  /// name; without a quantization it picks the repo's default.
  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) {
    final tag = quantization == null ? '' : ':$quantization';
    return pullModel('hf.co/$repoId$tag');
  }

  @override
  Future<void> deleteModel(String name) => _client.deleteModel(name);

  @override
  Future<ModelInstance> loadModel(String name, int contextLength) {
    throw UnsupportedError('Ollama does not support loading models.');
  }

  @override
  Future<void> unloadModel(String instanceId) {
    throw UnsupportedError('Ollama does not support unloading models.');
  }
}
