import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:utils/utils.dart';
import 'package:ollama_client/ollama_client.dart' as api;

class ModelMapper {
  domain.OllamaModel fromApiModel(api.OllamaModelDto model) {
    return domain.OllamaModel(
      name: model.name,
      model: model.model,
      modifiedAt: model.modifiedAt,
      size: model.size,
      digest: model.digest,
      details: model.details.map(
        (details) => domain.ModelDetails(
          parentModel: details.parentModel,
          format: details.format,
          family: details.family,
          families: details.families,
          parameterSize: details.parameterSize,
          quantizationLevel: details.quantizationLevel,
        ),
      ),
    );
  }

  api.OllamaModelDto toApiModel(domain.OllamaModel model) {
    return api.OllamaModelDto(
      name: model.name,
      model: model.model,
      modifiedAt: model.modifiedAt,
      size: model.size,
      digest: model.digest,
      details: model.details.map(
        (details) => api.ModelDetailsDto(
          parentModel: details.parentModel,
          format: details.format,
          family: details.family,
          families: details.families,
          parameterSize: details.parameterSize,
          quantizationLevel: details.quantizationLevel,
        ),
      ),
    );
  }
}
