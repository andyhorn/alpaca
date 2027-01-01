import 'package:models_domain/models_domain.dart' as domain;

abstract interface class ModelRepository {
  /// Lists the models on the connected server.
  Future<List<domain.Model>> listModels();

  /// Starts a download on the server, emitting progress events.
  ///
  /// The stream completes when the download succeeds. Cancelling the
  /// subscription stops watching; the server keeps downloading.
  Stream<domain.PullProgress> pullModel(String name);

  /// Downloads a GGUF model from the Hugging Face repo [repoId], emitting
  /// progress events like [pullModel]. [quantization] picks one of the
  /// repo's files, e.g. `Q4_K_M`; when null the server picks its default.
  Stream<domain.PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  });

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

  /// Deletes the downloaded model [name], removing its files and metadata
  /// from the server.
  ///
  /// Throws [domain.ModelInUseException] when the model is loaded, leaving
  /// the model and its files intact. Deleting a model that is not listed
  /// is a no-op.
  Future<void> deleteModel(String name);
}
