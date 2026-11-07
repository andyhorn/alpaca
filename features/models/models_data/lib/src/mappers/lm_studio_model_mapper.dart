import 'package:lm_studio_client/lm_studio_client.dart';
import 'package:models_domain/models_domain.dart';

/// Maps LM Studio model listings to the domain model.
class LmStudioModelMapper {
  const LmStudioModelMapper();

  /// LM Studio reports neither a modification date nor a digest, so both stay
  /// null.
  OllamaModel fromDto(LmStudioModelDto dto) {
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
    );
  }
}
