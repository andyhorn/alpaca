import 'package:models_domain/models_domain.dart' as domain;

abstract interface class ModelRepository {
  /// What this backend supports. Methods it does not support throw
  /// [UnsupportedError], so callers must check this first.
  domain.ModelCapabilities get capabilities;

  /// Lists the models on the connected server.
  Future<List<domain.OllamaModel>> listModels();

  /// Downloads a model from the registry, emitting progress events.
  ///
  /// The stream completes when the pull succeeds. Cancelling the
  /// subscription aborts the download and releases the connection.
  Stream<domain.PullProgress> pullModel(String name);

  /// Downloads a GGUF model from the Hugging Face repo [repoId], emitting
  /// progress events like [pullModel]. [quantization] picks one of the
  /// repo's files, e.g. `Q4_K_M`; when null the server picks its default.
  Stream<domain.PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  });

  /// Deletes a model from the server.
  Future<void> deleteModel(String name);

  /// Loads [name] into memory with [contextLength] tokens of context and
  /// returns the new instance, with the context length the server reports.
  /// The repository re-lists to read it, because the load response does not
  /// carry it, so a caller that also refreshes its own list lists twice.
  ///
  /// Loading a model that is already loaded creates a second instance, so
  /// callers that want one instance check the list first.
  Future<domain.ModelInstance> loadModel(String name, int contextLength);

  /// Unloads one loaded instance.
  Future<void> unloadModel(String instanceId);
}
