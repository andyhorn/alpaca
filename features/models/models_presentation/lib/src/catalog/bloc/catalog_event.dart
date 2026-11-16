/// Events accepted by `CatalogBloc`.
sealed class CatalogEvent {
  const CatalogEvent();
}

/// The search text changed. Searches are debounced, so typing fires one
/// request after the user pauses.
class CatalogQueryChanged extends CatalogEvent {
  const CatalogQueryChanged(this.query);

  final String query;
}

/// Searches [query] now, e.g. when the user presses enter or retries.
class CatalogSearchSubmitted extends CatalogEvent {
  const CatalogSearchSubmitted(this.query);

  final String query;
}

/// Loads the quantizations of [repoId] for the picker.
class CatalogRepoOpened extends CatalogEvent {
  const CatalogRepoOpened(this.repoId);

  final String repoId;
}
