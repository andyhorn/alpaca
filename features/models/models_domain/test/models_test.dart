import 'package:flutter_test/flutter_test.dart';
import 'package:models_domain/models_domain.dart';
import 'package:patch/patch.dart';

void main() {
  group('OllamaModel', () {
    test('serializes to and from JSON with details', () {
      final modifiedAt = DateTime.utc(2026, 3, 4);
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: modifiedAt,
        size: 1234,
        digest: 'abc',
        details: const ModelDetails(family: 'llama', parameterSize: '8B'),
      );

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.name, equals(model.name));
      expect(restored.model, equals(model.model));
      expect(restored.modifiedAt, equals(model.modifiedAt));
      expect(restored.size, equals(model.size));
      expect(restored.digest, equals(model.digest));
      expect(restored.details?.family, equals('llama'));
      expect(restored.details?.parameterSize, equals('8B'));
    });

    test('serializes without details', () {
      final model = OllamaModel(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2026, 3, 5),
        size: 5678,
        digest: 'def',
      );

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.details, isNull);
      expect(restored.size, equals(5678));
    });

    test('copyWith leaves modifiedAt and digest unchanged by default', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );

      final updated = model.copyWith(size: 9999);

      expect(updated.modifiedAt, equals(model.modifiedAt));
      expect(updated.digest, equals('abc'));
    });

    test('copyWith can replace and clear modifiedAt and digest', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );
      final replacement = DateTime.utc(2026, 3, 5);

      final replaced = model.copyWith(
        modifiedAt: Value(replacement),
        digest: const Value('def'),
      );
      final cleared = model.copyWith(
        modifiedAt: const Clear(),
        digest: const Clear(),
      );

      expect(replaced.modifiedAt, equals(replacement));
      expect(replaced.digest, equals('def'));
      expect(cleared.modifiedAt, isNull);
      expect(cleared.digest, isNull);
    });

    test('round-trips a model with no date or digest', () {
      const model = OllamaModel(name: 'qwen', model: 'qwen', size: 1234);

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.modifiedAt, isNull);
      expect(restored.digest, isNull);
    });

    test('copyWith updates non-nullable fields', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );

      final updated = model.copyWith(name: 'llama3:8b', size: 9999);

      expect(updated.name, equals('llama3:8b'));
      expect(updated.size, equals(9999));
      expect(updated.model, equals(model.model));
      expect(updated.modifiedAt, equals(model.modifiedAt));
      expect(updated.digest, equals(model.digest));
    });

    test('copyWith can set details to null', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
        details: const ModelDetails(family: 'llama'),
      );

      final updated = model.copyWith(details: const Value(null));

      expect(updated.details, isNull);
      expect(updated.name, equals(model.name));
    });

    test('copyWith can replace details', () {
      final model = OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 3, 4),
        size: 1234,
        digest: 'abc',
      );

      final updated = model.copyWith(
        details: const Value(ModelDetails(family: 'llama')),
      );

      expect(updated.details?.family, equals('llama'));
    });

    test('reads no instances when the key is missing', () {
      final restored = OllamaModel.fromJson({
        'name': 'qwen',
        'model': 'qwen',
        'size': 1,
      });

      expect(restored.instances, isEmpty);
      expect(restored.maxContextLength, isNull);
    });

    test('round-trips instances and the maximum context', () {
      const model = OllamaModel(
        name: 'qwen',
        model: 'qwen',
        size: 1,
        instances: [ModelInstance(id: 'qwen:2', contextLength: 8192)],
        maxContextLength: 262144,
      );

      final restored = OllamaModel.fromJson(model.toJson());

      expect(restored.instances, [
        const ModelInstance(id: 'qwen:2', contextLength: 8192),
      ]);
      expect(restored.maxContextLength, 262144);
    });

    test('copyWith can clear the maximum context', () {
      const model = OllamaModel(
        name: 'qwen',
        model: 'qwen',
        size: 1,
        maxContextLength: 4096,
      );

      expect(model.copyWith().maxContextLength, 4096);
      expect(
        model.copyWith(maxContextLength: const Clear()).maxContextLength,
        isNull,
      );
      expect(
        model.copyWith(maxContextLength: const Value(8192)).maxContextLength,
        8192,
      );
    });
  });

  group('ModelDetails', () {
    test('copyWith can set fields to null', () {
      const details = ModelDetails(family: 'llama', parameterSize: '8B');

      final updated = details.copyWith(family: const Value(null));

      expect(updated.family, isNull);
      expect(updated.parameterSize, equals('8B'));
    });

    test('copyWith updates families list', () {
      const details = ModelDetails(families: ['llama']);

      final updated = details.copyWith(families: const Value(['llama', 'gpt']));

      expect(updated.families, equals(['llama', 'gpt']));
    });

    test('serializes to and from JSON', () {
      const details = ModelDetails(
        parentModel: 'base',
        format: 'gguf',
        family: 'llama',
        families: ['llama', 'gpt'],
        parameterSize: '8B',
        quantizationLevel: 'Q4_0',
      );

      final restored = ModelDetails.fromJson(details.toJson());

      expect(restored.parentModel, equals(details.parentModel));
      expect(restored.format, equals(details.format));
      expect(restored.family, equals(details.family));
      expect(restored.families, equals(details.families));
      expect(restored.parameterSize, equals(details.parameterSize));
      expect(restored.quantizationLevel, equals(details.quantizationLevel));
    });
  });

  group('PullProgress', () {
    test('isComplete is true for success status', () {
      const progress = PullProgress(status: 'success');

      expect(progress.isComplete, isTrue);
    });

    test('isComplete is false for other statuses', () {
      const downloading = PullProgress(
        status: 'downloading',
        total: 100,
        completed: 50,
      );
      const manifest = PullProgress(status: 'pulling manifest');

      expect(downloading.isComplete, isFalse);
      expect(manifest.isComplete, isFalse);
    });

    test('fractionComplete is null without byte counters', () {
      const progress = PullProgress(status: 'pulling manifest');

      expect(progress.fractionComplete, isNull);
    });

    test('fractionComplete is null when total is zero', () {
      const progress = PullProgress(
        status: 'downloading',
        total: 0,
        completed: 0,
      );

      expect(progress.fractionComplete, isNull);
    });

    test(
      'fractionComplete is zero when total is set but completed missing',
      () {
        const progress = PullProgress(status: 'downloading', total: 100);

        expect(progress.fractionComplete, equals(0));
      },
    );

    test('fractionComplete is completed over total', () {
      const progress = PullProgress(
        status: 'downloading',
        total: 200,
        completed: 50,
      );

      expect(progress.fractionComplete, equals(0.25));
    });

    test('fractionComplete is clamped to one', () {
      const progress = PullProgress(
        status: 'downloading',
        total: 100,
        completed: 150,
      );

      expect(progress.fractionComplete, equals(1.0));
    });
  });
}
