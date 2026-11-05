import 'package:json_annotation/json_annotation.dart';

part 'delete_dto.g.dart';

/// A request to delete a model (`DELETE /api/delete`).
@JsonSerializable(fieldRename: FieldRename.snake)
class DeleteModelRequestDto {
  const DeleteModelRequestDto({required this.model});

  factory DeleteModelRequestDto.fromJson(Map<String, dynamic> json) =>
      _$DeleteModelRequestDtoFromJson(json);

  Map<String, dynamic> toJson() => _$DeleteModelRequestDtoToJson(this);

  final String model;
}
