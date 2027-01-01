/// Events accepted by `ModelsBloc`.
sealed class ModelsEvent {
  const ModelsEvent();
}

/// Loads (or reloads) the model list from the server.
class ModelsLoadRequested extends ModelsEvent {
  const ModelsLoadRequested();
}

/// Filters the model list client-side (D6).
class ModelsSearchChanged extends ModelsEvent {
  const ModelsSearchChanged(this.query);

  final String query;
}

/// Starts downloading [modelName] from the registry; ignored while another
/// pull is active (D-3).
class PullRequested extends ModelsEvent {
  const PullRequested(this.modelName);

  final String modelName;
}

/// Starts downloading one quantization of a Hugging Face repo picked in the
/// catalog; ignored while another pull is active (D-3).
class CatalogPullRequested extends ModelsEvent {
  const CatalogPullRequested(this.repoId, {this.quantization});

  final String repoId;

  /// The quantization to pull, e.g. `Q4_K_M`; null lets the server choose.
  final String? quantization;
}

/// Loads [modelName] with [contextLength] tokens of context.
class ModelLoadRequested extends ModelsEvent {
  const ModelLoadRequested(this.modelName, this.contextLength);

  final String modelName;
  final int contextLength;
}

/// Unloads one loaded instance of a model.
class ModelUnloadRequested extends ModelsEvent {
  const ModelUnloadRequested(this.instanceId);

  final String instanceId;
}

/// Deletes the downloaded model [modelName] from the server.
class ModelDeleteRequested extends ModelsEvent {
  const ModelDeleteRequested(this.modelName);

  final String modelName;
}

/// Replaces [instanceId] of [modelName] with a new instance loaded at
/// [contextLength].
class ModelContextChangeRequested extends ModelsEvent {
  const ModelContextChangeRequested({
    required this.modelName,
    required this.instanceId,
    required this.contextLength,
  });

  final String modelName;
  final String instanceId;
  final int contextLength;
}
