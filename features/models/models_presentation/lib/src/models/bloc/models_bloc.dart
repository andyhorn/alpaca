import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';
import 'package:utils/utils.dart';

import 'models_event.dart';
import 'models_state.dart';

/// Owns the models screen: loading the list, filtering it client-side,
/// pulling a model with live progress and cancellation, and deleting with
/// confirmation.
class ModelsBloc extends Bloc<ModelsEvent, ModelsState> {
  ModelsBloc({
    required this.listModels,
    required this.pullModel,
    required this.pullCatalogModel,
    required this.deleteModel,
    required this.loadModel,
    required this.unloadModel,
    required this.changeModelContext,
    required ModelCapabilities capabilities,
  }) : super(ModelsState(capabilities: capabilities)) {
    on<ModelsLoadRequested>(_onLoadRequested);
    on<ModelsSearchChanged>(_onSearchChanged);
    on<PullRequested>(_onPullRequested);
    on<CatalogPullRequested>(_onCatalogPullRequested);
    on<PullCancelled>(_onPullCancelled);
    on<ModelDeleteConfirmed>(_onDeleteConfirmed);
    on<ModelLoadRequested>(_onModelLoadRequested);
    on<ModelUnloadRequested>(_onModelUnloadRequested);
    on<ModelContextChangeRequested>(_onContextChangeRequested);
  }

  final ListModels listModels;
  final PullModel pullModel;
  final PullCatalogModel pullCatalogModel;
  final DeleteModel deleteModel;
  final LoadModel loadModel;
  final UnloadModel unloadModel;
  final ChangeModelContext changeModelContext;

  /// Subscription for the in-flight pull. Cancelling it aborts the download
  /// and releases the HTTP connection (D3).
  StreamSubscription<PullProgress>? _pullSubscription;

  /// Completes when the in-flight pull ends: false when its stream finished
  /// or failed, true when it was cancelled. A cancelled subscription never
  /// calls onDone (and with cancelOnError neither does a failed one), so
  /// without this the pull handler would wait forever.
  Completer<bool>? _pullDone;

  Future<void> _onLoadRequested(
    ModelsLoadRequested event,
    Emitter<ModelsState> emit,
  ) {
    return _load(emit);
  }

  Future<void> _load(Emitter<ModelsState> emit) async {
    emit(state.copyWith(isLoading: true, error: const Value(null)));
    try {
      final models = await listModels();
      emit(state.copyWith(isLoading: false, models: models));
    } catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          error: Value(describeBackendError(error)),
        ),
      );
    }
  }

  void _onSearchChanged(ModelsSearchChanged event, Emitter<ModelsState> emit) {
    emit(state.copyWith(query: event.query));
  }

  Future<void> _onPullRequested(
    PullRequested event,
    Emitter<ModelsState> emit,
  ) {
    final name = event.modelName.trim();
    return _runPull(name, () => pullModel(name), emit);
  }

  Future<void> _onCatalogPullRequested(
    CatalogPullRequested event,
    Emitter<ModelsState> emit,
  ) {
    final repoId = event.repoId;
    final quantization = event.quantization;
    final name = quantization == null ? repoId : '$repoId:$quantization';
    return _runPull(
      name,
      () => pullCatalogModel(repoId, quantization: quantization),
      emit,
    );
  }

  /// Runs one pull of [name], shown under that name, with progress from
  /// [start]. Pulls by name and from the catalog share this.
  Future<void> _runPull(
    String name,
    Stream<PullProgress> Function() start,
    Emitter<ModelsState> emit,
  ) async {
    // Single active pull (D-3): a second request while one runs is ignored.
    if (name.isEmpty || state.activePull != null) return;

    emit(
      state.copyWith(
        error: const Value(null),
        activePull: Value(
          ActivePull.initial(modelName: name, startedAt: clock.now()),
        ),
      ),
    );

    var failed = false;
    final done = Completer<bool>();
    _pullDone = done;
    _pullSubscription = start().listen(
      (progress) {
        // The success event completes the stream; onDone wraps up the pull.
        if (progress.isComplete) return;
        if (state.activePull case final active?) {
          emit(
            state.copyWith(
              activePull: Value(active.withProgress(progress, clock.now())),
            ),
          );
        }
      },
      onError: (Object error) {
        failed = true;
        emit(
          state.copyWith(
            activePull: const Value(null),
            error: Value(describeBackendError(error)),
          ),
        );
        if (!done.isCompleted) done.complete(false);
      },
      onDone: () {
        if (!done.isCompleted) done.complete(false);
      },
      cancelOnError: true,
    );
    // A cancelled pull returns at once: by now a newer pull may own the
    // subscription and the progress card, so it must touch neither.
    if (await done.future) return;
    _pullSubscription = null;
    _pullDone = null;
    if (failed) return;
    // Defensive: nothing else clears activePull while a pull runs.
    if (state.activePull == null) return;

    // The pull succeeded: clear the progress card and refresh the list (D-4).
    emit(state.copyWith(activePull: const Value(null)));
    await _load(emit);
  }

  Future<void> _onPullCancelled(
    PullCancelled event,
    Emitter<ModelsState> emit,
  ) async {
    final subscription = _pullSubscription;
    if (subscription == null) return;
    _pullSubscription = null;
    _finishPull(cancelled: true);
    emit(state.copyWith(activePull: const Value(null)));
    // Cancelling the subscription closes the underlying HTTP response (D3).
    await subscription.cancel();
  }

  Future<void> _onDeleteConfirmed(
    ModelDeleteConfirmed event,
    Emitter<ModelsState> emit,
  ) async {
    final name = event.modelName;
    emit(state.copyWith(deletingModel: Value(name), error: const Value(null)));
    try {
      await deleteModel(name);
      emit(
        state.copyWith(
          deletingModel: const Value(null),
          models: [
            for (final model in state.models)
              if (model.name != name) model,
          ],
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          deletingModel: const Value(null),
          error: Value(describeBackendError(error)),
        ),
      );
    }
  }

  Future<void> _onModelLoadRequested(
    ModelLoadRequested event,
    Emitter<ModelsState> emit,
  ) {
    return _runLoadAction(
      key: event.modelName,
      requested: (event.modelName, event.contextLength),
      emit: emit,
      skipReason: (models) {
        final isLoaded = models.any(
          (model) =>
              model.name == event.modelName && model.instances.isNotEmpty,
        );
        return isLoaded ? '${event.modelName} is already loaded.' : null;
      },
      action: () => loadModel(event.modelName, event.contextLength),
    );
  }

  Future<void> _onModelUnloadRequested(
    ModelUnloadRequested event,
    Emitter<ModelsState> emit,
  ) {
    return _runLoadAction(
      key: event.instanceId,
      emit: emit,
      skipReason: (models) => _missingInstance(models, event.instanceId),
      action: () => unloadModel(event.instanceId),
    );
  }

  Future<void> _onContextChangeRequested(
    ModelContextChangeRequested event,
    Emitter<ModelsState> emit,
  ) {
    return _runLoadAction(
      key: event.instanceId,
      requested: (event.modelName, event.contextLength),
      emit: emit,
      skipReason: (models) => _missingInstance(models, event.instanceId),
      action: () => changeModelContext(
        name: event.modelName,
        instanceId: event.instanceId,
        contextLength: event.contextLength,
      ),
    );
  }

  String? _missingInstance(List<OllamaModel> models, String instanceId) {
    final exists = models.any(
      (model) => model.instances.any((instance) => instance.id == instanceId),
    );
    return exists ? null : '$instanceId is no longer loaded.';
  }

  /// Runs a load, unload or context change for [key]. The list is refreshed
  /// before, and the action is skipped with the message from [skipReason]
  /// when the fresh list shows it no longer applies, such as a load that
  /// finished after the client timed out. The list is refreshed again after,
  /// so the screen shows what the server really holds even when the action
  /// failed.
  Future<void> _runLoadAction({
    required String key,
    required Emitter<ModelsState> emit,
    required String? Function(List<OllamaModel> models) skipReason,
    required Future<Object?> Function() action,
    (String modelName, int contextLength)? requested,
  }) async {
    if (!state.capabilities.canManageLoad || state.isBusy(key)) return;

    emit(
      state.copyWith(
        busy: {...state.busy, key},
        error: const Value(null),
        requestedContext: switch (requested) {
          (final modelName, final length) => {
            ...state.requestedContext,
            modelName: length,
          },
          null => state.requestedContext,
        },
      ),
    );
    String? error;
    try {
      await _refresh(emit);
      error = skipReason(state.models);
      if (error == null) await action();
    } catch (caught) {
      error = describeBackendError(caught);
    }
    try {
      await _refresh(emit);
    } catch (caught) {
      error ??= describeBackendError(caught);
    }
    emit(
      state.copyWith(busy: {...state.busy}..remove(key), error: Value(error)),
    );
  }

  Future<void> _refresh(Emitter<ModelsState> emit) async {
    final models = await listModels();
    emit(state.copyWith(models: models));
  }

  void _finishPull({required bool cancelled}) {
    final done = _pullDone;
    _pullDone = null;
    if (done != null && !done.isCompleted) done.complete(cancelled);
  }

  @override
  Future<void> close() {
    _pullSubscription?.cancel();
    _finishPull(cancelled: true);
    return super.close();
  }
}
