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

  /// Deletes a model from the server.
  Future<void> deleteModel(String name);
}
