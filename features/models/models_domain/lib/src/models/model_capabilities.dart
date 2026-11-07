/// What a backend can do with its models.
///
/// The models screen reads this to show only the actions the backend supports.
class ModelCapabilities {
  const ModelCapabilities({
    required this.canPull,
    required this.canDelete,
    required this.canManageLoad,
  });

  /// Whether models can be downloaded to the server.
  final bool canPull;

  /// Whether models can be deleted from the server.
  final bool canDelete;

  /// Whether models can be loaded into and unloaded from memory.
  final bool canManageLoad;

  @override
  bool operator ==(Object other) =>
      other is ModelCapabilities &&
      other.canPull == canPull &&
      other.canDelete == canDelete &&
      other.canManageLoad == canManageLoad;

  @override
  int get hashCode => Object.hash(canPull, canDelete, canManageLoad);
}
