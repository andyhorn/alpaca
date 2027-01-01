import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:models_presentation/models_presentation.dart';

import '../../support/fake_exceptions.dart';
import '../../support/fake_model_repository.dart';

void main() {
  group('ModelDeleteRequested', () {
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
        loadModel: LoadModel(repository),
        unloadModel: UnloadModel(repository),
        changeModelContext: ChangeModelContext(repository),
        deleteModel: DeleteModel(repository),
      );
      addTearDown(bloc.close);
    });

    Future<ModelsState> settle(ModelsEvent event) async {
      final done = bloc.stream.firstWhere((state) => state.busy.isEmpty);
      bloc.add(event);
      return done;
    }

    test('deletes the model and removes it from the list', () async {
      final state = await settle(const ModelDeleteRequested('llama3'));

      expect(repository.deletedModels, ['llama3']);
      expect(repository.calls, ['list', 'delete', 'list']);
      expect(state.models.map((model) => model.name), ['mistral']);
      expect(state.error, isNull);
    });

    test('deleting one model leaves the others intact', () async {
      await settle(const ModelDeleteRequested('llama3'));

      expect(repository.models.map((model) => model.name), ['mistral']);
    });

    test('blocks a loaded model and leaves it in the list', () async {
      repository.models = [
        testModel('llama3').copyWith(
          instances: const [ModelInstance(id: 'llama3')],
        ),
        testModel('mistral'),
      ];

      final state = await settle(const ModelDeleteRequested('llama3'));

      expect(repository.deletedModels, isEmpty);
      expect(repository.calls, ['list', 'list']); // no delete call
      expect(state.models.map((model) => model.name), ['llama3', 'mistral']);
      expect(
        state.error,
        'llama3 is loaded. Unload it before deleting it.',
      );
    });

    test('a failed delete keeps the model and shows an error', () async {
      repository.deleteError = const FakeApiException(
        'model is loaded',
        statusCode: 400,
      );

      final state = await settle(const ModelDeleteRequested('llama3'));

      expect(repository.deletedModels, isEmpty);
      expect(repository.calls, ['list', 'delete', 'list']);
      expect(state.models.map((model) => model.name), ['llama3', 'mistral']);
      expect(state.error, 'model is loaded');
    });

    test('a network failure keeps the model and shows guidance', () async {
      repository.deleteError = const FakeNetworkException('refused');

      final state = await settle(const ModelDeleteRequested('llama3'));

      expect(state.models.map((model) => model.name), ['llama3', 'mistral']);
      expect(state.error, contains('Could not reach'));
    });

    test('a failed re-list before the delete skips the delete', () async {
      repository.listError = const FakeNetworkException('refused');

      final state = await settle(const ModelDeleteRequested('llama3'));

      expect(repository.calls, ['list', 'list']);
      expect(repository.deletedModels, isEmpty);
      expect(state.error, contains('Could not reach'));
    });

    test('marks the model busy while the delete runs', () async {
      final gate = Completer<void>();
      repository.deleteGate = gate.future;

      bloc.add(const ModelDeleteRequested('llama3'));
      final busyState = await bloc.stream.firstWhere(
        (state) => state.isBusy('llama3'),
      );
      expect(busyState.busy, {'llama3'});

      gate.complete();
      final done = await bloc.stream.firstWhere(
        (state) => state.busy.isEmpty,
      );
      expect(done.isBusy('llama3'), isFalse);
      expect(done.models.map((model) => model.name), ['mistral']);
    });

    test('ignores a second delete for a busy model', () async {
      final gate = Completer<void>();
      repository.deleteGate = gate.future;

      bloc
        ..add(const ModelDeleteRequested('llama3'))
        ..add(const ModelDeleteRequested('llama3'));
      await bloc.stream.firstWhere((state) => state.isBusy('llama3'));
      gate.complete();
      await bloc.stream.firstWhere((state) => state.busy.isEmpty);

      expect(repository.calls.where((call) => call == 'delete'), hasLength(1));
    });

    test('deleting a model that is already gone is a no-op', () async {
      final state = await settle(const ModelDeleteRequested('gone'));

      expect(repository.deletedModels, isEmpty);
      expect(repository.calls, ['list', 'list']);
      expect(state.error, isNull);
      expect(state.models, hasLength(2));
    });
  });
}
