// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hugging_face_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HfModelDto _$HfModelDtoFromJson(Map<String, dynamic> json) => HfModelDto(
  id: json['id'] as String,
  downloads: (json['downloads'] as num?)?.toInt() ?? 0,
  likes: (json['likes'] as num?)?.toInt() ?? 0,
  pipelineTag: json['pipeline_tag'] as String?,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
);

HfFileDto _$HfFileDtoFromJson(Map<String, dynamic> json) => HfFileDto(
  type: json['type'] as String,
  path: json['path'] as String,
  size: (json['size'] as num?)?.toInt() ?? 0,
);
