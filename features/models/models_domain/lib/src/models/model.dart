import 'package:json_annotation/json_annotation.dart';
import 'package:patch/patch.dart';

part 'model.g.dart';

@JsonSerializable()
class ModelDetails {
  final String? parentModel;
  final String? format;
  final String? family;
  final List<String>? families;
  final String? parameterSize;
  final String? quantizationLevel;

  const ModelDetails({
    this.parentModel,
    this.format,
    this.family,
    this.families,
    this.parameterSize,
    this.quantizationLevel,
  });

  factory ModelDetails.fromJson(Map<String, dynamic> json) =>
      _$ModelDetailsFromJson(json);
  Map<String, dynamic> toJson() => _$ModelDetailsToJson(this);

  ModelDetails copyWith({
    Patch<String?> parentModel = const Unchanged(),
    Patch<String?> format = const Unchanged(),
    Patch<String?> family = const Unchanged(),
    Patch<List<String>?> families = const Unchanged(),
    Patch<String?> parameterSize = const Unchanged(),
    Patch<String?> quantizationLevel = const Unchanged(),
  }) {
    return ModelDetails(
      parentModel: parentModel.resolve(this.parentModel),
      format: format.resolve(this.format),
      family: family.resolve(this.family),
      families: families.resolve(this.families),
      parameterSize: parameterSize.resolve(this.parameterSize),
      quantizationLevel: quantizationLevel.resolve(this.quantizationLevel),
    );
  }
}

/// A loaded copy of a model, with the context length it was loaded with.
@JsonSerializable()
class ModelInstance {
  final String id;
  final int? contextLength;

  const ModelInstance({required this.id, this.contextLength});

  factory ModelInstance.fromJson(Map<String, dynamic> json) =>
      _$ModelInstanceFromJson(json);
  Map<String, dynamic> toJson() => _$ModelInstanceToJson(this);

  @override
  bool operator ==(Object other) =>
      other is ModelInstance &&
      other.id == id &&
      other.contextLength == contextLength;

  @override
  int get hashCode => Object.hash(id, contextLength);
}

@JsonSerializable()
class OllamaModel {
  final String name;
  final String model;
  final DateTime? modifiedAt;
  final int size;
  final String? digest;
  final ModelDetails? details;

  /// The human-friendly display name, when available from the backend.
  /// Ollama servers do not provide a display name; LM Studio does.
  final String? displayName;

  /// The loaded instances of this model. Empty when it is not loaded, and
  /// always empty on backends that do not report loading.
  final List<ModelInstance> instances;

  /// The largest context length the model supports, when the backend says.
  final int? maxContextLength;

  const OllamaModel({
    required this.name,
    required this.model,
    this.modifiedAt,
    required this.size,
    this.digest,
    this.details,
    this.displayName,
    this.instances = const [],
    this.maxContextLength,
  });

  factory OllamaModel.fromJson(Map<String, dynamic> json) =>
      _$OllamaModelFromJson(json);
  Map<String, dynamic> toJson() => _$OllamaModelToJson(this);

  OllamaModel copyWith({
    String? name,
    String? model,
    Patch<DateTime?> modifiedAt = const Unchanged(),
    int? size,
    Patch<String?> digest = const Unchanged(),
    Patch<ModelDetails?> details = const Unchanged(),
    Patch<String?> displayName = const Unchanged(),
    List<ModelInstance>? instances,
    Patch<int?> maxContextLength = const Unchanged(),
  }) {
    return OllamaModel(
      name: name ?? this.name,
      model: model ?? this.model,
      modifiedAt: modifiedAt.resolve(this.modifiedAt),
      size: size ?? this.size,
      digest: digest.resolve(this.digest),
      details: details.resolve(this.details),
      displayName: displayName.resolve(this.displayName),
      instances: instances ?? this.instances,
      maxContextLength: maxContextLength.resolve(this.maxContextLength),
    );
  }
}
