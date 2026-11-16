import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:ollama_client/ollama_client.dart';

import '../../support/fake_model_repository.dart';

void main() {
  late FakeModelRepository repository;
  late ModelsBloc bloc;

  setUp(() {
    repository = FakeModelRepository(
      models: [
        testModel('llama3'),
        testModel(
          'mistral',
          family: 'mistral',
          parameterSize: '7B',
          quantizationLevel: 'Q5_K_S',
        ),
      ],
    );
    bloc = ModelsBloc(
      listModels: ListModels(repository),
      pullModel: PullModel(repository),
      pullCatalogModel: PullCatalogModel(repository),
      deleteModel: DeleteModel(repository),
      loadModel: LoadModel(repository),
      unloadModel: UnloadModel(repository),
      changeModelContext: ChangeModelContext(repository),
      capabilities: repository.capabilities,
    );
    addTearDown(bloc.close);
  });

  Future<void> load() async {
    bloc.add(const ModelsLoadRequested());
    await bloc.stream.firstWhere((state) => !state.isLoading);
  }

  group('capabilities', () {
    ModelsBloc blocWith(ModelCapabilities capabilities) {
      final created = ModelsBloc(
        listModels: ListModels(repository),
        pullModel: PullModel(repository),
        pullCatalogModel: PullCatalogModel(repository),
        deleteModel: DeleteModel(repository),
        loadModel: LoadModel(repository),
        unloadModel: UnloadModel(repository),
        changeModelContext: ChangeModelContext(repository),
        capabilities: capabilities,
      );
      addTearDown(created.close);
      return created;
    }

    test('seeds the state with a full capability set', () {
      const full = ModelCapabilities(
        canPull: true,
        canDelete: true,
        canManageLoad: true,
      );

      expect(blocWith(full).state.capabilities, full);
    });

    test('seeds the state with an empty capability set', () {
      const none = ModelCapabilities(
        canPull: false,
        canDelete: false,
        canManageLoad: false,
      );

      expect(blocWith(none).state.capabilities, none);
    });
  });

  group('ModelsLoadRequested', () {
    test('loads the model list', () async {
      await load();

      expect(bloc.state.models, hasLength(2));
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.error, isNull);
    });

    test('maps a network failure to friendly copy', () async {
      repository.listError = const OllamaNetworkException('refused');
      await load();

      expect(bloc.state.error, contains('Could not reach the Ollama server'));
      expect(bloc.state.models, isEmpty);
    });

    test('shows API error details as-is', () async {
      repository.listError = const OllamaApiException('boom', statusCode: 500);
      await load();

      expect(bloc.state.error, 'boom');
    });

    test('maps a timeout to friendly copy', () async {
      repository.listError = TimeoutException('slow');
      await load();

      expect(bloc.state.error, contains('took too long'));
    });
  });

  group('ModelsSearchChanged', () {
    test('filters case-insensitively over name and details', () async {
      await load();

      bloc.add(const ModelsSearchChanged('MIS'));
      await bloc.stream.firstWhere((state) => state.query == 'MIS');

      expect(
        bloc.state.filteredModels.map((model) => model.name),
        equals(['mistral']),
      );
    });

    test('matches on parameter size and quantization', () async {
      await load();

      bloc.add(const ModelsSearchChanged('7b'));
      await bloc.stream.firstWhere((state) => state.query == '7b');
      expect(bloc.state.filteredModels.single.name, 'mistral');

      bloc.add(const ModelsSearchChanged('q4_k_m'));
      await bloc.stream.firstWhere((state) => state.query == 'q4_k_m');
      expect(bloc.state.filteredModels.single.name, 'llama3');
    });

    test('returns everything for an empty query', () async {
      await load();

      bloc.add(const ModelsSearchChanged('  '));
      await bloc.stream.firstWhere((state) => state.query == '  ');

      expect(bloc.state.filteredModels, hasLength(2));
    });
  });

  group('PullRequested', () {
    test(
      'streams progress into activePull and reloads the list on success',
      () async {
        final controller = StreamController<PullProgress>();
        addTearDown(controller.close);
        repository.pullStream = (_) => controller.stream;
        await load();

        bloc.add(const PullRequested('phi3'));
        await bloc.stream.firstWhere((state) => state.activePull != null);
        expect(bloc.state.activePull!.modelName, 'phi3');
        expect(repository.pulledModels, ['phi3']);

        controller.add(
          const PullProgress(
            status: 'downloading',
            total: 1000,
            completed: 250,
          ),
        );
        await bloc.stream.firstWhere(
          (state) => state.activePull?.progress.completed == 250,
        );
        expect(bloc.state.activePull!.fractionComplete, 0.25);

        repository.models = [...repository.models, testModel('phi3')];
        controller.add(const PullProgress(status: 'success'));
        await controller.close();
        await bloc.stream.firstWhere(
          (state) => state.models.length == 3 && !state.isLoading,
        );

        expect(bloc.state.models, hasLength(3));
        expect(bloc.state.activePull, isNull);
        expect(repository.listCallCount, 2);
        expect(bloc.state.error, isNull);
      },
    );

    test('ignores a blank model name', () async {
      bloc.add(const PullRequested('   '));
      await Future<void>.delayed(Duration.zero);

      expect(repository.pulledModels, isEmpty);
      expect(bloc.state.activePull, isNull);
    });

    test('ignores a second pull while one is active', () async {
      final controller = StreamController<PullProgress>();
      addTearDown(controller.close);
      repository.pullStream = (_) => controller.stream;
      await load();

      bloc.add(const PullRequested('phi3'));
      await bloc.stream.firstWhere((state) => state.activePull != null);
      bloc.add(const PullRequested('gemma'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.pulledModels, ['phi3']);
      expect(bloc.state.activePull!.modelName, 'phi3');
    });

    test('surfaces a pull failure and clears the progress', () async {
      final controller = StreamController<PullProgress>();
      addTearDown(controller.close);
      repository.pullStream = (_) => controller.stream;
      await load();

      bloc.add(const PullRequested('nope'));
      await bloc.stream.firstWhere((state) => state.activePull != null);
      controller.addError(
        const OllamaApiException(
          "model 'nope' not found, try pulling it first",
        ),
      );
      await bloc.stream.firstWhere((state) => state.error != null);

      expect(bloc.state.activePull, isNull);
      expect(bloc.state.error, contains('not found'));
      expect(repository.listCallCount, 1); // no reload after a failure
    });

    test('PullCancelled aborts the pull without reloading', () async {
      var cancelled = false;
      final controller = StreamController<PullProgress>(
        onCancel: () => cancelled = true,
      );
      addTearDown(controller.close);
      repository.pullStream = (_) => controller.stream;
      await load();

      bloc.add(const PullRequested('phi3'));
      await bloc.stream.firstWhere((state) => state.activePull != null);
      bloc.add(const PullCancelled());
      await bloc.stream.firstWhere((state) => state.activePull == null);
      await Future<void>.delayed(Duration.zero);

      expect(cancelled, isTrue);
      expect(repository.listCallCount, 1);
      expect(bloc.state.error, isNull);
    });
  });

  group('CatalogPullRequested', () {
    test('pulls the quantization and reloads after success', () async {
      await load();

      bloc.add(
        const CatalogPullRequested(
          'unsloth/Qwen3-4B-GGUF',
          quantization: 'Q4_K_M',
        ),
      );
      await bloc.stream.firstWhere((state) => state.activePull != null);
      await bloc.stream.firstWhere((state) => !state.isLoading);

      expect(repository.catalogPulls, [
        (repoId: 'unsloth/Qwen3-4B-GGUF', quantization: 'Q4_K_M'),
      ]);
      expect(repository.listCallCount, 2);
    });

    test('shows the repo and quantization as the pull name', () async {
      final controller = StreamController<PullProgress>();
      addTearDown(controller.close);
      repository.pullStream = (_) => controller.stream;
      await load();

      bloc.add(const CatalogPullRequested('a/b', quantization: 'Q8_0'));
      final state = await bloc.stream.firstWhere(
        (state) => state.activePull != null,
      );

      expect(state.activePull!.modelName, 'a/b:Q8_0');
    });

    test('is ignored while another pull runs', () async {
      final controller = StreamController<PullProgress>();
      addTearDown(controller.close);
      repository.pullStream = (_) => controller.stream;
      await load();

      bloc.add(const PullRequested('phi3'));
      await bloc.stream.firstWhere((state) => state.activePull != null);
      bloc.add(const CatalogPullRequested('a/b', quantization: 'Q8_0'));
      await Future<void>.delayed(Duration.zero);

      expect(repository.catalogPulls, isEmpty);
      expect(bloc.state.activePull!.modelName, 'phi3');
    });
  });

  group('pull handler lifetime', () {
    test('a new pull after stopping the old one is left alone', () async {
      final first = StreamController<PullProgress>();
      final second = StreamController<PullProgress>();
      addTearDown(first.close);
      addTearDown(second.close);
      var call = 0;
      repository.pullStream = (_) => ++call == 1 ? first.stream : second.stream;
      await load();

      bloc.add(const PullRequested('phi3'));
      await bloc.stream.firstWhere((state) => state.activePull != null);
      bloc.add(const PullCancelled());
      await bloc.stream.firstWhere((state) => state.activePull == null);
      bloc.add(const PullRequested('qwen3'));
      await bloc.stream.firstWhere(
        (state) => state.activePull?.modelName == 'qwen3',
      );
      await Future<void>.delayed(Duration.zero);

      // The stopped pull's handler must not clear the new pull's card.
      expect(bloc.state.activePull?.modelName, 'qwen3');
      second.add(const PullProgress(status: 'downloading', total: 10));
      await bloc.stream.firstWhere(
        (state) => state.activePull?.progress.status == 'downloading',
      );
      expect(repository.listCallCount, 1);
    });

    test('a failed pull frees the slot for the next one', () async {
      var call = 0;
      repository.pullStream = (_) => ++call == 1
          ? Stream.error(const OllamaApiException('boom'))
          : Stream.value(const PullProgress(status: 'success'));
      await load();

      bloc.add(const PullRequested('phi3'));
      await bloc.stream.firstWhere((state) => state.error != null);
      bloc.add(const PullRequested('qwen3'));
      // One wait, subscribed before the reload: chained firstWhere calls
      // can miss a state emitted between them.
      await bloc.stream.firstWhere(
        (state) => repository.listCallCount == 2 && !state.isLoading,
      );

      expect(repository.pulledModels, ['phi3', 'qwen3']);
      expect(repository.listCallCount, 2);
    });
  });

  group('ModelDeleteConfirmed', () {
    test('deletes the model and removes it from state', () async {
      await load();

      bloc.add(const ModelDeleteConfirmed('mistral'));
      await bloc.stream.firstWhere((state) => state.models.length == 1);

      expect(repository.deletedModels, ['mistral']);
      expect(bloc.state.models.single.name, 'llama3');
      expect(bloc.state.deletingModel, isNull);
    });

    test('reports a delete failure and keeps the model', () async {
      repository.deleteError = const OllamaApiException('cannot delete');
      await load();

      bloc.add(const ModelDeleteConfirmed('mistral'));
      await bloc.stream.firstWhere((state) => state.error != null);

      expect(bloc.state.error, 'cannot delete');
      expect(bloc.state.models, hasLength(2));
      expect(bloc.state.deletingModel, isNull);
    });
  });

  group('ActivePull', () {
    final t0 = DateTime.utc(2026, 1, 1);

    test('computes speed and ETA from successive samples', () {
      var pull = ActivePull.initial(modelName: 'phi3', startedAt: t0);
      pull = pull.withProgress(
        const PullProgress(status: 'downloading', total: 1000, completed: 100),
        t0.add(const Duration(seconds: 1)),
      );
      expect(pull.speedBytesPerSecond, isNull); // one byte sample so far

      pull = pull.withProgress(
        const PullProgress(status: 'downloading', total: 1000, completed: 300),
        t0.add(const Duration(seconds: 3)),
      );
      expect(pull.fractionComplete, 0.3);
      expect(pull.speedBytesPerSecond, 100); // 200 bytes over 2 seconds
      expect(pull.estimatedTimeRemaining, const Duration(seconds: 7));
    });

    test('keeps percent, speed, and ETA across counter-less steps', () {
      var pull = ActivePull.initial(modelName: 'phi3', startedAt: t0)
          .withProgress(
            const PullProgress(
              status: 'downloading',
              digest: 'sha256:aa',
              total: 1000,
              completed: 100,
            ),
            t0.add(const Duration(seconds: 1)),
          );
      pull = pull.withProgress(
        const PullProgress(
          status: 'downloading',
          digest: 'sha256:aa',
          total: 1000,
          completed: 300,
        ),
        t0.add(const Duration(seconds: 3)),
      );
      expect(pull.speedBytesPerSecond, 100);

      pull = pull.withProgress(
        const PullProgress(status: 'verifying sha256 digest'),
        t0.add(const Duration(seconds: 4)),
      );

      expect(pull.progress.status, 'verifying sha256 digest');
      expect(pull.fractionComplete, 0.3); // does not blink to null
      expect(pull.speedBytesPerSecond, 100);
      expect(pull.estimatedTimeRemaining, const Duration(seconds: 7));
    });

    test('aggregates interleaved digests into overall percent and speed', () {
      var pull = ActivePull.initial(modelName: 'qwen3', startedAt: t0);
      // Two layers downloading concurrently; events arrive interleaved.
      pull = pull.withProgress(
        const PullProgress(
          status: 'pulling sha256:aa',
          digest: 'sha256:aa',
          total: 1000,
          completed: 100,
        ),
        t0,
      );
      pull = pull.withProgress(
        const PullProgress(
          status: 'pulling sha256:bb',
          digest: 'sha256:bb',
          total: 500,
          completed: 50,
        ),
        t0.add(const Duration(milliseconds: 100)),
      );
      pull = pull.withProgress(
        const PullProgress(
          status: 'pulling sha256:aa',
          digest: 'sha256:aa',
          total: 1000,
          completed: 400,
        ),
        t0.add(const Duration(milliseconds: 300)),
      );
      pull = pull.withProgress(
        const PullProgress(
          status: 'pulling sha256:bb',
          digest: 'sha256:bb',
          total: 500,
          completed: 250,
        ),
        t0.add(const Duration(milliseconds: 400)),
      );

      // 650 of 1500 bytes across both layers; a per-event delta would have
      // gone negative on every digest switch.
      expect(pull.overallCompleted, 650);
      expect(pull.overallTotal, 1500);
      expect(pull.fractionComplete, closeTo(650 / 1500, 1e-9));
      // (650 - 100) bytes over the 400ms window anchored at the first sample.
      expect(pull.speedBytesPerSecond, closeTo(1375, 1e-9));
      expect(pull.estimatedTimeRemaining, const Duration(microseconds: 618182));
    });

    test('counts announced layer totals before their bytes arrive', () {
      var pull = ActivePull.initial(modelName: 'phi3', startedAt: t0)
          .withProgress(
            const PullProgress(
              status: 'downloading',
              digest: 'sha256:aa',
              total: 1000,
              completed: 500,
            ),
            t0,
          );
      // A later layer announces its total with no bytes yet: the overall
      // percent accounts for it and the speed window survives the
      // counter-less event.
      pull = pull
          .withProgress(
            const PullProgress(
              status: 'pulling sha256:bb',
              digest: 'sha256:bb',
              total: 1000,
            ),
            t0.add(const Duration(milliseconds: 100)),
          )
          .withProgress(
            const PullProgress(
              status: 'downloading',
              digest: 'sha256:aa',
              total: 1000,
              completed: 900,
            ),
            t0.add(const Duration(milliseconds: 400)),
          );

      expect(pull.overallTotal, 2000);
      expect(pull.fractionComplete, closeTo(900 / 2000, 1e-9));
      // (900 - 500) bytes over 400ms.
      expect(pull.speedBytesPerSecond, closeTo(1000, 1e-9));
    });

    test('hides speed until the window passes the warm-up', () {
      var pull = ActivePull.initial(modelName: 'phi3', startedAt: t0)
          .withProgress(
            const PullProgress(
              status: 'downloading',
              digest: 'sha256:aa',
              total: 1000,
              completed: 100,
            ),
            t0,
          );
      pull = pull.withProgress(
        const PullProgress(
          status: 'downloading',
          digest: 'sha256:aa',
          total: 1000,
          completed: 900,
        ),
        t0.add(const Duration(milliseconds: 50)),
      );
      expect(pull.speedBytesPerSecond, isNull); // 50ms window: too noisy

      pull = pull.withProgress(
        const PullProgress(
          status: 'downloading',
          digest: 'sha256:aa',
          total: 1000,
          completed: 950,
        ),
        t0.add(const Duration(milliseconds: 250)),
      );
      expect(pull.speedBytesPerSecond, closeTo((950 - 100) / 0.25, 1e-6));
    });

    test('reseeds the window when a counter restarts', () {
      var pull = ActivePull.initial(modelName: 'phi3', startedAt: t0)
          .withProgress(
            const PullProgress(
              status: 'downloading',
              digest: 'sha256:aa',
              total: 1000,
              completed: 500,
            ),
            t0,
          );
      // Same digest reporting a lower counter (e.g. a restarted transfer):
      // the aggregate drops below the window anchor, so speed restarts
      // instead of going negative.
      pull = pull.withProgress(
        const PullProgress(
          status: 'downloading',
          digest: 'sha256:aa',
          total: 1000,
          completed: 10,
        ),
        t0.add(const Duration(seconds: 1)),
      );

      expect(pull.speedBytesPerSecond, isNull);
      expect(pull.estimatedTimeRemaining, isNull);
    });
  });
}
