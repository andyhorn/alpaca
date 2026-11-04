// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pull_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PullRequestDto _$PullRequestDtoFromJson(Map<String, dynamic> json) =>
    PullRequestDto(
      model: json['model'] as String,
      stream: json['stream'] as bool? ?? true,
    );

Map<String, dynamic> _$PullRequestDtoToJson(PullRequestDto instance) =>
    <String, dynamic>{'model': instance.model, 'stream': instance.stream};

PullProgressDto _$PullProgressDtoFromJson(Map<String, dynamic> json) =>
    PullProgressDto(
      status: json['status'] as String?,
      digest: json['digest'] as String?,
      total: (json['total'] as num?)?.toInt(),
      completed: (json['completed'] as num?)?.toInt(),
      error: json['error'] as String?,
    );

Map<String, dynamic> _$PullProgressDtoToJson(PullProgressDto instance) =>
    <String, dynamic>{
      'status': instance.status,
      'digest': instance.digest,
      'total': instance.total,
      'completed': instance.completed,
      'error': instance.error,
    };
