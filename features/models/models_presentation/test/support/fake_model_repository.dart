import 'dart:async';

import 'package:models_domain/models_domain.dart';

/// Creates a test model with the given name and default values.
Model testModel(String name) {
  return Model(
    name: name,
    key: name,
    modifiedAt: DateTime.utc(2026, 1, 1),
    size: 4700000000,
    digest: 'digest-$name',
  );
}

/// A configurable in-memory [ModelRepository] for bloc and widget tests.
class FakeModelRepository implements ModelRepository {
  final List<Model> _models;
  final Stream<PullProgress> Function(String)? pullStreamFactory;
  final bool canPull;
  final bool canDelete;
  final bool canManageLoad;
  var catalogPulls = <({String repoId, String? quantization})>[];

  FakeModelRepository({
    List<Model>? models,
    Stream<PullProgress> Function(String)? pullStream,
    ModelCapabilities? capabilities,
  }) : _models = models ?? <Model>[],
       canPull = capabilities?.canPull ?? true,
       canDelete = capabilities?.canDelete ?? true,
       canManageLoad = capabilities?.canManageLoad ?? false,
       _canCancelPull = capabilities?.canCancelPull ?? true,
       pullStreamFactory = pullStream;

  final bool _canCancelPull;

  @override
  ModelCapabilities get capabilities => ModelCapabilities(
        canPull: canPull,
        canDelete: canDelete,
        canManageLoad: canManageLoad,
        canCancelPull: _canCancelPull,
      );

  @override
  Future<List<Model>> listModels() async => List.unmodifiable(_models);

  @override
  Stream<PullProgress> pullModel(String name) {
    if (pullStreamFactory case final factory?) {
      return factory(name);
    }
    return const Stream.empty();
  }

  @override
  Stream<PullProgress> pullFromHuggingFace(
    String repoId, {
    String? quantization,
  }) {
    catalogPulls.add((repoId: repoId, quantization: quantization));
    return pullModel(repoId);
  }

  @override
  Future<void> deleteModel(String name) async {
    _models.removeWhere((m) => m.key == name);
  }

  @override
  Future<ModelInstance> loadModel(String name, int contextLength) async {
    return ModelInstance(id: name, contextLength: contextLength);
  }

  @override
  Future<void> unloadModel(String instanceId) async {}
}
