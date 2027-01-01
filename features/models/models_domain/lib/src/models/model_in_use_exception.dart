/// Thrown when a model cannot be deleted because it is loaded.
///
/// The model and its downloaded files are left intact; the caller should
/// tell the user to unload the model first.
class ModelInUseException implements Exception {
  const ModelInUseException(this.message);

  /// A human-readable explanation, e.g. that the model must be unloaded
  /// before it can be deleted.
  final String message;

  @override
  String toString() => message;
}
