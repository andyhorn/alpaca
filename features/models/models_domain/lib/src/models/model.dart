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

@JsonSerializable()
class OllamaModel {
  final String name;
  final String model;
  final DateTime modifiedAt;
  final int size;
  final String digest;
  final ModelDetails? details;

  const OllamaModel({
    required this.name,
    required this.model,
    required this.modifiedAt,
    required this.size,
    required this.digest,
    this.details,
  });

  factory OllamaModel.fromJson(Map<String, dynamic> json) =>
      _$OllamaModelFromJson(json);
  Map<String, dynamic> toJson() => _$OllamaModelToJson(this);

  OllamaModel copyWith({
    String? name,
    String? model,
    DateTime? modifiedAt,
    int? size,
    String? digest,
    Patch<ModelDetails?> details = const Unchanged(),
  }) {
    return OllamaModel(
      name: name ?? this.name,
      model: model ?? this.model,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      size: size ?? this.size,
      digest: digest ?? this.digest,
      details: details.resolve(this.details),
    );
  }
}
