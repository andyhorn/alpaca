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

/// Aborts the active pull by cancelling its stream subscription (D3).
class PullCancelled extends ModelsEvent {
  const PullCancelled();
}

/// Deletes a model after the user confirmed the dialog (D-5).
class ModelDeleteConfirmed extends ModelsEvent {
  const ModelDeleteConfirmed(this.modelName);

  final String modelName;
}
