import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:lm_studio_client/lm_studio_client.dart' as api;

/// Maps LM Studio model listings to the domain model.
class LmStudioModelMapper {
  /// LM Studio reports neither a modification date nor a digest, so both stay
  /// null.
  domain.OllamaModel fromApiModel(api.LmStudioModelDto model) {
    return domain.OllamaModel(
      name: model.key,
      model: model.key,
      size: model.sizeBytes ?? 0,
      details: domain.ModelDetails(
        format: model.format,
        family: model.architecture,
        parameterSize: model.paramsString,
        quantizationLevel: model.quantization?.name,
      ),
    );
  }
}
