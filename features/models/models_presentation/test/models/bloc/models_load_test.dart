import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';
import 'package:ollama_client/ollama_client.dart';

import '../../support/fake_model_repository.dart';

void main() {
  group('load management', () {
    const manageLoad = ModelCapabilities(
      canPull: false,
      canDelete: false,
      canManageLoad: true,
    );

    late FakeModelRepository lmRepository;
    late ModelsBloc lmBloc;

    setUp(() {
      lmRepository = FakeModelRepository(
        models: [testModel('qwen')],
        capabilities: manageLoad,
      );
      lmBloc = ModelsBloc(
        listModels: ListModels(lmRepository),
        pullModel: PullModel(lmRepository),
        pullCatalogModel: PullCatalogModel(lmRepository),
        deleteModel: DeleteModel(lmRepository),
        loadModel: LoadModel(lmRepository),
        unloadModel: UnloadModel(lmRepository),
        changeModelContext: ChangeModelContext(lmRepository),
        capabilities: lmRepository.capabilities,
      );
      addTearDown(lmBloc.close);
    });

    void seedLoaded() {
      lmRepository.models = [
        testModel('qwen').copyWith(
          instances: const [
            ModelInstance(id: 'qwen'),
            ModelInstance(id: 'qwen:2'),
          ],
        ),
      ];
    }

    Future<ModelsState> settle(ModelsEvent event) async {
      final done = lmBloc.stream.firstWhere((state) => state.busy.isEmpty);
      lmBloc.add(event);
      return done;
    }

    test('load re-lists before and after the action', () async {
      final state = await settle(const ModelLoadRequested('qwen', 8192));

      expect(lmRepository.calls, ['list', 'load', 'list']);
      expect(lmRepository.loadedModels.single, (
        name: 'qwen',
        contextLength: 8192,
      ));
      expect(state.error, isNull);
      expect(state.models, hasLength(1));
    });

    test('skips a load when the fresh list shows the model loaded', () async {
      lmRepository.models = [
        testModel('qwen')
            .copyWith(instances: const [ModelInstance(id: 'qwen')]),
      ];

      final state = await settle(const ModelLoadRequested('qwen', 8192));

      expect(lmRepository.calls, ['list', 'list']);
      expect(lmRepository.loadedModels, isEmpty);
      expect(state.error, 'qwen is already loaded.');
    });

    test('skips an unload when the instance is already gone', () async {
      final state = await settle(const ModelUnloadRequested('qwen:2'));

      expect(lmRepository.calls, ['list', 'list']);
      expect(lmRepository.unloadedInstances, isEmpty);
      expect(state.error, 'qwen:2 is no longer loaded.');
    });

    test('remembers the requested context when the load fails', () async {
      lmRepository.loadError = Exception('boom');

      final state = await settle(const ModelLoadRequested('qwen', 16384));

      expect(state.error, isNotNull);
      expect(state.requestedContext, {'qwen': 16384});
    });

    test('marks the model busy while the load runs', () async {
      final gate = Completer<void>();
      lmRepository.loadGate = gate.future;

      lmBloc.add(const ModelLoadRequested('qwen', 8192));
      final busyState = await lmBloc.stream.firstWhere(
        (state) => state.isBusy('qwen'),
      );
      expect(busyState.busy, {'qwen'});

      gate.complete();
      final done = await lmBloc.stream.firstWhere(
        (state) => state.busy.isEmpty,
      );
      expect(done.isBusy('qwen'), isFalse);
    });

    test('ignores a second load for a busy model', () async {
      final gate = Completer<void>();
      lmRepository.loadGate = gate.future;

      lmBloc
        ..add(const ModelLoadRequested('qwen', 8192))
        ..add(const ModelLoadRequested('qwen', 4096));
      await lmBloc.stream.firstWhere((state) => state.isBusy('qwen'));
      gate.complete();
      await lmBloc.stream.firstWhere((state) => state.busy.isEmpty);

      expect(lmRepository.calls.where((call) => call == 'load'), hasLength(1));
    });

    test(
      'a failed load reports through describeBackendError and re-lists',
      () async {
        lmRepository.loadError = const OllamaApiException(
          'not enough memory',
          statusCode: 500,
        );

        final state = await settle(const ModelLoadRequested('qwen', 8192));

        expect(state.error, 'not enough memory');
        expect(lmRepository.calls, ['list', 'load', 'list']);
      },
    );

    test('unload re-lists before and after the action', () async {
      seedLoaded();
      final state = await settle(const ModelUnloadRequested('qwen:2'));

      expect(lmRepository.calls, ['list', 'unload', 'list']);
      expect(lmRepository.unloadedInstances, ['qwen:2']);
      expect(state.error, isNull);
    });

    test('a failed unload shows the error', () async {
      seedLoaded();
      lmRepository.unloadError = const OllamaNetworkException('refused');

      final state = await settle(const ModelUnloadRequested('qwen'));

      expect(state.error, contains('Could not reach'));
    });

    test('a context change unloads, then loads', () async {
      seedLoaded();
      final state = await settle(
        const ModelContextChangeRequested(
          modelName: 'qwen',
          instanceId: 'qwen:2',
          contextLength: 16384,
        ),
      );

      expect(lmRepository.calls, ['list', 'unload', 'load', 'list']);
      expect(lmRepository.loadedModels.single.contextLength, 16384);
      expect(state.error, isNull);
    });

    test('a failed unload stops the context change before loading', () async {
      seedLoaded();
      lmRepository.unloadError = const OllamaApiException(
        'busy',
        statusCode: 500,
      );

      final state = await settle(
        const ModelContextChangeRequested(
          modelName: 'qwen',
          instanceId: 'qwen',
          contextLength: 16384,
        ),
      );

      expect(lmRepository.calls, ['list', 'unload', 'list']);
      expect(lmRepository.loadedModels, isEmpty);
      expect(state.error, 'busy');
    });

    test('a failed load after the unload still re-lists', () async {
      seedLoaded();
      lmRepository.loadError = const OllamaApiException(
        'no memory',
        statusCode: 500,
      );

      final state = await settle(
        const ModelContextChangeRequested(
          modelName: 'qwen',
          instanceId: 'qwen',
          contextLength: 16384,
        ),
      );

      expect(lmRepository.calls, ['list', 'unload', 'load', 'list']);
      expect(state.error, 'no memory');
    });

    test('a failed re-list before the action skips the action', () async {
      lmRepository.listError = const OllamaNetworkException('refused');

      final state = await settle(const ModelLoadRequested('qwen', 8192));

      expect(lmRepository.calls, ['list', 'list']);
      expect(state.error, contains('Could not reach'));
    });

    test('ignores actions when the backend cannot manage loading', () async {
      final ollamaRepository = FakeModelRepository(
        models: [testModel('llama3')],
      );
      final ollamaBloc = ModelsBloc(
        listModels: ListModels(ollamaRepository),
        pullModel: PullModel(ollamaRepository),
        pullCatalogModel: PullCatalogModel(ollamaRepository),
        deleteModel: DeleteModel(ollamaRepository),
        loadModel: LoadModel(ollamaRepository),
        unloadModel: UnloadModel(ollamaRepository),
        changeModelContext: ChangeModelContext(ollamaRepository),
        capabilities: ollamaRepository.capabilities,
      );
      addTearDown(ollamaBloc.close);

      ollamaBloc
        ..add(const ModelLoadRequested('llama3', 8192))
        ..add(const ModelUnloadRequested('llama3'));
      await Future<void>.delayed(Duration.zero);

      expect(ollamaRepository.calls, isEmpty);
      expect(ollamaBloc.state.busy, isEmpty);
    });
  });
}
