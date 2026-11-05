import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';

/// Immutable state rendered by `ModelsView`.
class ModelsState {
  /// Starts in the loading state: the screen dispatches `ModelsLoadRequested`
  /// as soon as the bloc is created, so the first frame shows a spinner
  /// instead of an empty list.
  const ModelsState({
    this.isLoading = true,
    this.error,
    this.models = const [],
    this.query = '',
    this.activePull,
    this.deletingModel,
  });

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
  }) {
    return ModelsState(
      isLoading: isLoading ?? this.isLoading,
      error: error.resolve(this.error),
      models: models ?? this.models,
      query: query ?? this.query,
      activePull: activePull.resolve(this.activePull),
      deletingModel: deletingModel.resolve(this.deletingModel),
    );
  }
}

/// The pull in flight, with byte-counter samples for speed and ETA (D-2:
/// pure state logic, no timers in the UI).
class ActivePull {
  const ActivePull({
    required this.modelName,
    required this.startedAt,
    required this.sampledAt,
    required this.progress,
    this.previousSampledAt,
    this.previousCompleted,
  });

  /// The state before the first progress event arrives.
  factory ActivePull.initial({
    required String modelName,
    required DateTime startedAt,
  }) {
    return ActivePull(
      modelName: modelName,
      startedAt: startedAt,
      sampledAt: startedAt,
      progress: const PullProgress(status: 'starting'),
    );
  }

  final String modelName;
  final DateTime startedAt;

  /// When [progress] was recorded.
  final DateTime sampledAt;

  /// The latest progress event from the pull stream.
  final PullProgress progress;

  /// The previous sample with byte counters, kept for speed computation.
  final DateTime? previousSampledAt;
  final int? previousCompleted;

  double? get fractionComplete => progress.fractionComplete;

  /// Records [next] as the latest sample at [now], keeping the previous byte
  /// counter when both samples have one.
  ActivePull withProgress(PullProgress next, DateTime now) {
    final previous = progress.completed;
    final comparable = previous != null && next.completed != null;
    return ActivePull(
      modelName: modelName,
      startedAt: startedAt,
      sampledAt: now,
      progress: next,
      previousSampledAt: comparable ? sampledAt : null,
      previousCompleted: comparable ? previous : null,
    );
  }

  /// Download speed in bytes/second from the last two byte samples; null
  /// until two comparable samples exist or when the counter restarted.
  double? get speedBytesPerSecond {
    final previous = previousCompleted;
    final previousAt = previousSampledAt;
    final completed = progress.completed;
    if (previous == null || previousAt == null || completed == null) {
      return null;
    }
    final elapsedMs = sampledAt.difference(previousAt).inMilliseconds;
    if (elapsedMs <= 0) return null;
    final bytes = completed - previous;
    if (bytes < 0) return null;
    return bytes * 1000 / elapsedMs;
  }

  /// Time left to download the remaining bytes; null while speed or byte
  /// counters are unknown.
  Duration? get estimatedTimeRemaining {
    final speed = speedBytesPerSecond;
    final total = progress.total;
    final completed = progress.completed;
    if (speed == null || speed <= 0 || total == null || completed == null) {
      return null;
    }
    final remaining = total - completed;
    if (remaining <= 0) return Duration.zero;
    return Duration(milliseconds: (remaining / speed * 1000).round());
  }
}
