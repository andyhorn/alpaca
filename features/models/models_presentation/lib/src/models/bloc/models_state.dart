import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';

/// Immutable state rendered by `ModelsView`.
class ModelsState {
  /// Starts in the loading state: the screen dispatches `ModelsLoadRequested`
  /// as soon as the bloc is created, so the first frame shows a spinner
  /// instead of an empty list.
  const ModelsState({
    required this.capabilities,
    this.isLoading = true,
    this.error,
    this.models = const [],
    this.query = '',
    this.activePull,
    this.deletingModel,
    this.busy = const {},
    this.requestedContext = const {},
  });

  /// What the connected backend supports; the view gates actions on it.
  final ModelCapabilities capabilities;

  /// Whether a list load is in flight.
  final bool isLoading;

  /// The user-facing error message, when the last operation failed.
  final String? error;

  /// All models on the connected server.
  final List<OllamaModel> models;

  /// The current search query (D6: filtered client-side).
  final String query;

  /// The pull in flight, when one is active (D-3: at most one).
  final ActivePull? activePull;

  /// The model being deleted, while a confirmed delete is in flight.
  final String? deletingModel;

  /// Model names and instance ids with a load, unload or context change in
  /// flight. A load is keyed by model name; an unload or change by instance
  /// id.
  final Set<String> busy;

  /// The context length last asked for per model name, kept so a dialog
  /// reopens at it after a load or change fails.
  final Map<String, int> requestedContext;

  bool isBusy(String key) => busy.contains(key);

  bool get isPulling => activePull != null;

  /// Models matching [query], case-insensitively over name, family,
  /// parameter size, and quantization (D6).
  List<OllamaModel> get filteredModels {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return models;
    return [
      for (final model in models)
        if (_matches(model, needle)) model,
    ];
  }

  static bool _matches(OllamaModel model, String needle) {
    final details = model.details;
    return model.name.toLowerCase().contains(needle) ||
        _contains(details?.family, needle) ||
        _contains(details?.parameterSize, needle) ||
        _contains(details?.quantizationLevel, needle);
  }

  static bool _contains(String? value, String needle) =>
      value != null && value.toLowerCase().contains(needle);

  ModelsState copyWith({
    bool? isLoading,
    Patch<String?> error = const Unchanged(),
    List<OllamaModel>? models,
    String? query,
    Patch<ActivePull?> activePull = const Unchanged(),
    Patch<String?> deletingModel = const Unchanged(),
    Set<String>? busy,
    Map<String, int>? requestedContext,
  }) {
    return ModelsState(
      capabilities: capabilities,
      isLoading: isLoading ?? this.isLoading,
      error: error.resolve(this.error),
      models: models ?? this.models,
      query: query ?? this.query,
      activePull: activePull.resolve(this.activePull),
      deletingModel: deletingModel.resolve(this.deletingModel),
      busy: busy ?? this.busy,
      requestedContext: requestedContext ?? this.requestedContext,
    );
  }
}

/// The pull in flight (D-2: pure state logic, no timers in the UI).
///
/// Ollama multiplexes progress for every layer of a model into one stream:
/// byte-counter events per digest, interleaved with counter-less steps
/// (layer starts, verifying, writing) and, for sharded models, overlapping
/// digests. Per-event deltas are therefore unreliable — a layer start wipes
/// a naive previous-sample window and a digest switch makes the delta
/// negative, which is what made speed and ETA flicker or disappear.
///
/// Instead this tracks the latest counters per digest and aggregates them:
/// percent covers every layer the server has announced, and speed is a
/// running average of total bytes over a window anchored at the first
/// sample, so it stays on screen and stable for the whole pull.
class ActivePull {
  const ActivePull({
    required this.modelName,
    required this.startedAt,
    required this.progress,
    this.completedByDigest = const {},
    this.totalByDigest = const {},
    this.sampledAt,
    this.windowStartedAt,
    this.windowStartedBytes,
  });

  /// The state before the first progress event arrives.
  factory ActivePull.initial({
    required String modelName,
    required DateTime startedAt,
  }) {
    return ActivePull(
      modelName: modelName,
      startedAt: startedAt,
      progress: const PullProgress(status: 'starting'),
    );
  }

  /// Warm-up before the first speed reading is shown: windows shorter than
  /// this produce absurd rates from just a few bytes of difference.
  static const speedWarmup = Duration(milliseconds: 200);

  final String modelName;
  final DateTime startedAt;

  /// The latest raw progress event; drives the status text.
  final PullProgress progress;

  /// Latest byte counters per digest. A layer-start event registers its
  /// total before any bytes arrive, so the overall percent and ETA account
  /// for upcoming layers too.
  final Map<String, int> completedByDigest;
  final Map<String, int> totalByDigest;

  /// When the latest byte-counter sample arrived.
  final DateTime? sampledAt;

  /// Speed-window anchor: when the window started and the aggregate byte
  /// count at that moment.
  final DateTime? windowStartedAt;
  final int? windowStartedBytes;

  /// Bytes downloaded across all layers seen so far.
  int get overallCompleted =>
      completedByDigest.values.fold(0, (sum, bytes) => sum + bytes);

  /// Bytes to download across all layers announced so far.
  int get overallTotal =>
      totalByDigest.values.fold(0, (sum, bytes) => sum + bytes);

  /// Overall fraction downloaded, 0..1; null until the first layer total is
  /// announced (e.g. while pulling the manifest).
  double? get fractionComplete {
    final total = overallTotal;
    if (total <= 0) return progress.fractionComplete;
    return (overallCompleted / total).clamp(0.0, 1.0);
  }

  /// Records [next] as the latest progress event at [now].
  ///
  /// Counter events update the per-digest sample and extend the speed
  /// window; counter-less steps only advance the status, keeping percent,
  /// speed, and ETA on screen.
  ActivePull withProgress(PullProgress next, DateTime now) {
    final digest = next.digest ?? '';
    final completedByDigest = {...this.completedByDigest};
    final totalByDigest = {...this.totalByDigest};
    if (next.completed case final completed?) {
      completedByDigest[digest] = completed;
    }
    if (next.total case final total?) {
      totalByDigest[digest] = total;
    }

    if (next.completed == null) {
      return ActivePull(
        modelName: modelName,
        startedAt: startedAt,
        progress: next,
        completedByDigest: completedByDigest,
        totalByDigest: totalByDigest,
        sampledAt: sampledAt,
        windowStartedAt: windowStartedAt,
        windowStartedBytes: windowStartedBytes,
      );
    }

    final overall = completedByDigest.values.fold(
      0,
      (int sum, int bytes) => sum + bytes,
    );
    var windowAt = windowStartedAt;
    var windowBytes = windowStartedBytes;
    if (windowAt == null || windowBytes == null || overall < windowBytes) {
      // First byte sample (or a restarted counter): seed a fresh window.
      windowAt = now;
      windowBytes = overall;
    }
    return ActivePull(
      modelName: modelName,
      startedAt: startedAt,
      progress: next,
      completedByDigest: completedByDigest,
      totalByDigest: totalByDigest,
      sampledAt: now,
      windowStartedAt: windowAt,
      windowStartedBytes: windowBytes,
    );
  }

  /// Download speed in bytes/second, averaged over the window since the
  /// first sample; null during warm-up and before any byte counters arrive.
  double? get speedBytesPerSecond {
    final windowAt = windowStartedAt;
    final windowBytes = windowStartedBytes;
    final sampled = sampledAt;
    if (windowAt == null || windowBytes == null || sampled == null) {
      return null;
    }
    final elapsed = sampled.difference(windowAt);
    if (elapsed < speedWarmup) return null;
    final bytes = overallCompleted - windowBytes;
    if (bytes < 0) return null;
    return bytes * Duration.microsecondsPerSecond / elapsed.inMicroseconds;
  }

  /// Time left to download the remaining bytes at the current average
  /// speed; null while speed or layer totals are unknown.
  Duration? get estimatedTimeRemaining {
    final speed = speedBytesPerSecond;
    final total = overallTotal;
    if (speed == null || speed <= 0 || total <= 0) return null;
    final remaining = total - overallCompleted;
    if (remaining <= 0) return Duration.zero;
    return Duration(
      microseconds: (remaining / speed * Duration.microsecondsPerSecond)
          .round(),
    );
  }
}
