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

/// Aborts the active pull by cancelling its stream subscription (D3).
class PullCancelled extends ModelsEvent {
  const PullCancelled();
}

/// Deletes a model after the user confirmed the dialog (D-5).
class ModelDeleteConfirmed extends ModelsEvent {
  const ModelDeleteConfirmed(this.modelName);

  final String modelName;
}

/// Loads [modelName] with [contextLength] tokens of context. Only reachable
/// when the backend can manage loading.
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
