// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_prompt_configuration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SystemPromptConfiguration _$SystemPromptConfigurationFromJson(
  Map<String, dynamic> json,
) => SystemPromptConfiguration(
  globalPrompt: json['globalPrompt'] as String?,
  modelPrompts:
      (json['modelPrompts'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const {},
);

Map<String, dynamic> _$SystemPromptConfigurationToJson(
  SystemPromptConfiguration instance,
) => <String, dynamic>{
  'globalPrompt': instance.globalPrompt,
  'modelPrompts': instance.modelPrompts,
};
