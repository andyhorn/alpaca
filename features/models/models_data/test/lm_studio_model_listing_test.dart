import 'package:flutter_test/flutter_test.dart';
import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_data/models_data.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ollama_client/ollama_client.dart';

class _FakeLmStudioClient extends LmStudioClient {
  _FakeLmStudioClient(this.models) : super(Uri.parse('http://localhost:1234'));

  final List<LmStudioModelDto> models;

  @override
  Future<List<LmStudioModelDto>> listModels() async => models;
}

class _FakeOllamaClient extends OllamaClient {
  _FakeOllamaClient() : super(Uri.parse('http://localhost:11434'));
}

void main() {
  group('LmStudioModelRepository', () {
    final repository = LmStudioModelRepository(
      _FakeLmStudioClient(const [
        LmStudioModelDto(
          key: 'qwen/qwen3.5-9b',
          type: 'llm',
          architecture: 'qwen3',
          quantization: QuantizationDto(name: 'Q4_K_M'),
          sizeBytes: 5000,
          paramsString: '9B',
          format: 'gguf',
        ),
        LmStudioModelDto(key: 'bare', type: 'llm'),
      ]),
    );

    test('listModels maps keys, size and details', () async {
      final models = await repository.listModels();

      expect(models.map((model) => model.name), ['qwen/qwen3.5-9b', 'bare']);
      final first = models.first;
      expect(first.model, 'qwen/qwen3.5-9b');
      expect(first.size, 5000);
      expect(first.modifiedAt, isNull);
      expect(first.digest, isNull);
      expect(first.details?.family, 'qwen3');
      expect(first.details?.parameterSize, '9B');
      expect(first.details?.quantizationLevel, 'Q4_K_M');
      expect(first.details?.format, 'gguf');
    });

    test('listModels tolerates missing optional fields', () async {
      final models = await repository.listModels();

      expect(models.last.size, 0);
    });

    test('capabilities allow load management only', () {
      expect(
        repository.capabilities,
        const ModelCapabilities(
          canPull: false,
          canDelete: false,
          canManageLoad: true,
        ),
      );
    });

    test('pullModel throws UnsupportedError', () {
      expect(() => repository.pullModel('x'), throwsUnsupportedError);
    });

    test('deleteModel throws UnsupportedError', () {
      expect(() => repository.deleteModel('x'), throwsUnsupportedError);
    });
  });

  group('ModelRepositoryImpl capabilities', () {
    test('allow pull and delete but not load management', () {
      final repository = ModelRepositoryImpl(_FakeOllamaClient());

      expect(
        repository.capabilities,
        const ModelCapabilities(
          canPull: true,
          canDelete: true,
          canManageLoad: false,
        ),
      );
    });
  });
}
