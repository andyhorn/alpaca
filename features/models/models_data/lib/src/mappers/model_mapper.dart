import 'package:ollama_client/ollama_client.dart';
import 'package:models_domain/models_domain.dart';

/// Maps DTOs from the shared Ollama client to the domain models.
class ModelMapper {
  /// Convert an [OllamaModelDto] to a domain [OllamaModel].
  static OllamaModel modelFromDto(OllamaModelDto dto) {
    return OllamaModel(
      name: dto.name,
      model: dto.model,
      modifiedAt: dto.modifiedAt,
      size: dto.size,
      digest: dto.digest,
      details: dto.details == null
          ? null
          : ModelDetails(
              parentModel: dto.details?.parentModel,
              format: dto.details?.format,
              family: dto.details?.family,
              families: dto.details?.families,
              parameterSize: dto.details?.parameterSize,
              quantizationLevel: dto.details?.quantizationLevel,
            ),
      displayName: null, // Ollama does not provide display names
    );
  }

  /// Convert a [PullProgressDto] to a domain [PullProgress].
  static PullProgress pullFromDto(PullProgressDto dto) {
    return PullProgress(
      status: dto.status,
      digest: dto.digest,
      total: dto.total,
      completed: dto.completed,
    );
  }
}
