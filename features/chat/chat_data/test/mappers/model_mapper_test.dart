import 'package:chat_data/src/mappers/model_mapper.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';

void main() {
  group('ModelMapper', () {
    final mapper = ModelMapper();

    test('maps api model to domain model with details', () {
      final apiModel = OllamaModelDto(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 1, 1),
        size: 1234,
        digest: 'abc',
        details: ModelDetailsDto(
          parentModel: 'parent',
          format: 'gguf',
          family: 'llama',
          families: ['llama'],
          parameterSize: '8B',
          quantizationLevel: 'Q4_0',
        ),
      );

      final domainModel = mapper.fromApiModel(apiModel);

      expect(domainModel.name, equals('llama3'));
      expect(domainModel.model, equals('llama3:latest'));
      expect(domainModel.size, equals(1234));
      expect(domainModel.details, isNotNull);
      expect(domainModel.details!.family, equals('llama'));
      expect(domainModel.details!.families, equals(['llama']));
    });

    test('maps api model without details to null details', () {
      final apiModel = OllamaModelDto(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2026, 1, 2),
        size: 5678,
        digest: 'def',
      );

      final domainModel = mapper.fromApiModel(apiModel);

      expect(domainModel.details, isNull);
    });

    test('maps domain model to api model with details', () {
      final domainModel = domain.OllamaModel(
        name: 'llama3',
        model: 'llama3:latest',
        modifiedAt: DateTime.utc(2026, 1, 1),
        size: 1234,
        digest: 'abc',
        details: const domain.ModelDetails(
          family: 'llama',
          parameterSize: '8B',
        ),
      );

      final apiModel = mapper.toApiModel(domainModel);

      expect(apiModel.name, equals('llama3'));
      expect(apiModel.details?.family, equals('llama'));
      expect(apiModel.details?.parameterSize, equals('8B'));
    });

    test('maps domain model without details to null details', () {
      final domainModel = domain.OllamaModel(
        name: 'mistral',
        model: 'mistral:latest',
        modifiedAt: DateTime.utc(2026, 1, 2),
        size: 5678,
        digest: 'def',
      );

      final apiModel = mapper.toApiModel(domainModel);

      expect(apiModel.details, isNull);
    });
  });
}
