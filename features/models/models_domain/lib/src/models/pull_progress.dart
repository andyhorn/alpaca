/// A progress event emitted while pulling a model from the registry.
///
/// Byte-based: [total] and [completed] are the download size in bytes for
/// the current [digest]. Events without byte counters (e.g. manifest or
/// verification steps) leave them null.
class PullProgress {
  const PullProgress({this.status, this.digest, this.total, this.completed});

  /// The current step, e.g. `pulling manifest`, `downloading`, `success`.
  /// Absent on error events.
  final String? status;

  /// The digest being downloaded, while downloading or verifying.
  final String? digest;

  /// The total size in bytes of the current digest.
  final int? total;

  /// The completed bytes of the current digest.
  final int? completed;

  /// The status while a finished download waits to be listed.
  static const statusFinishing = 'finishing';

  /// True when the pull finished successfully.
  bool get isComplete => status == 'success';

  /// True when the download finished but the model is not listed yet.
  bool get isFinishing => status == statusFinishing;

  /// The fraction of the current digest downloaded, in the range 0..1.
  ///
  /// Null when no byte counters are available for the current step
  /// (e.g. manifest or verification events).
  double? get fractionComplete {
    if (total == null || total == 0) return null;
    if (completed == null) return 0;
    return (completed! / total!).clamp(0.0, 1.0);
  }
}
