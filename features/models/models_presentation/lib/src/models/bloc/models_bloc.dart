import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:patch/patch.dart';

import 'models_event.dart';
import 'models_state.dart';

/// Owns the models screen: loading the list, filtering it client-side,
/// pulling a model with live progress and cancellation, and deleting with
/// confirmation.
class ModelsBloc extends Bloc<ModelsEvent, ModelsState> {
  ModelsBloc({
    required this.listModels,
    required this.pullModel,
    required this.deleteModel,
  }) : super(const ModelsState()) {
    on<ModelsLoadRequested>(_onLoadRequested);
    on<ModelsSearchChanged>(_onSearchChanged);
    on<PullRequested>(_onPullRequested);
    on<PullCancelled>(_onPullCancelled);
    on<ModelDeleteConfirmed>(_onDeleteConfirmed);
  }

  final ListModels listModels;
  final PullModel pullModel;
  final DeleteModel deleteModel;

  /// Subscription for the in-flight pull. Cancelling it aborts the download
  /// and releases the HTTP connection (D3).
  StreamSubscription<PullProgress>? _pullSubscription;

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
        state.copyWith(isLoading: false, error: Value(_describe(error))),
      );
    }
  }

  void _onSearchChanged(
    ModelsSearchChanged event,
    Emitter<ModelsState> emit,
  ) {
    emit(state.copyWith(query: event.query));
  }

  Future<void> _onPullRequested(
    PullRequested event,
    Emitter<ModelsState> emit,
  ) async {
    final name = event.modelName.trim();
    // Single active pull (D-3): a second request while one runs is ignored.
    if (name.isEmpty || state.activePull != null) return;

    emit(
      state.copyWith(
        error: const Value(null),
        activePull: Value(
          ActivePull.initial(modelName: name, startedAt: DateTime.now()),
        ),
      ),
    );

    var failed = false;
    final done = Completer<void>();
    _pullSubscription = pullModel(name).listen(
      (progress) {
        // The success event completes the stream; onDone wraps up the pull.
        if (progress.isComplete) return;
        if (state.activePull case final active?) {
          emit(
            state.copyWith(
              activePull: Value(active.withProgress(progress, DateTime.now())),
            ),
          );
        }
      },
      onError: (Object error) {
        failed = true;
        emit(
          state.copyWith(
            activePull: const Value(null),
            error: Value(_describe(error)),
          ),
        );
      },
      onDone: () {
        if (!done.isCompleted) done.complete();
      },
      cancelOnError: true,
    );
    await done.future;
    _pullSubscription = null;
    if (failed) return;
    // activePull was cleared under us only by PullCancelled; a cancelled
    // pull does not reload the list.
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
          error: Value(_describe(error)),
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _pullSubscription?.cancel();
    return super.close();
  }

  /// Maps failures to what the user should do about them. Server-provided
  /// API errors are shown as-is: they are usually actionable ("model 'x' not
  /// found, try pulling it first").
  static String _describe(Object error) {
    if (error is OllamaNetworkException) {
      return 'Could not reach the Ollama server. Check that it is running '
          'and that the server URL in settings is correct.';
    }
    if (error is OllamaApiException) {
      final detail = error.message.trim();
      return detail.isNotEmpty ? detail : 'The server returned an error.';
    }
    if (error is TimeoutException) {
      return 'The server took too long to respond.';
    }
    final message = error.toString().trim();
    return message.isEmpty ? 'Something went wrong.' : message;
  }
}
