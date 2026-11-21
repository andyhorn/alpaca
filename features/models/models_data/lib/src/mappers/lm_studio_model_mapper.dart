import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

/// Maps LM Studio model listings to the domain model.
class LmStudioModelMapper {
  const LmStudioModelMapper();

  /// LM Studio reports neither a modification date nor a digest, so both stay
  /// null.
  OllamaModel fromDto(LmStudioModelDto dto) {
    final instances = [
      for (final instance in dto.loadedInstances) ?instanceFromDto(instance),
    ];
    return OllamaModel(
      name: dto.key,
      model: dto.key,
      size: dto.sizeBytes ?? 0,
      details: ModelDetails(
        format: dto.format,
        family: dto.architecture,
        parameterSize: dto.paramsString,
        quantizationLevel: dto.quantization?.name,
      ),
      instances: instances,
      maxContextLength: dto.maxContextLength,
      displayName: dto.displayName,
    );
  }

  /// Maps a loaded instance, or null when the server sent it without an id.
  ModelInstance? instanceFromDto(LoadedInstanceDto dto) {
    if (dto.id case final id?) {
      return ModelInstance(id: id, contextLength: dto.config?.contextLength);
    }
    return null;
  }
}
