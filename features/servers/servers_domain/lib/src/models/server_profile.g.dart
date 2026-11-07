// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ServerProfile _$ServerProfileFromJson(Map<String, dynamic> json) =>
    ServerProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
      prompts: json['prompts'] == null
          ? const SystemPromptConfiguration()
          : SystemPromptConfiguration.fromJson(
              json['prompts'] as Map<String, dynamic>,
            ),
      backendType:
          $enumDecodeNullable(_$BackendTypeEnumMap, json['backendType']) ??
          .ollama,
    );

Map<String, dynamic> _$ServerProfileToJson(ServerProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'url': instance.url,
      'addedAt': instance.addedAt.toIso8601String(),
      'prompts': instance.prompts.toJson(),
      'backendType': _$BackendTypeEnumMap[instance.backendType]!,
    };

const _$BackendTypeEnumMap = {
  BackendType.ollama: 'ollama',
  BackendType.lmStudio: 'lmStudio',
};
