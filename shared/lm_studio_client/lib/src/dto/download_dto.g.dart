// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'download_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DownloadModelRequestDto _$DownloadModelRequestDtoFromJson(
  Map<String, dynamic> json,
) => DownloadModelRequestDto(
  model: json['model'] as String,
  quantization: json['quantization'] as String?,
);

Map<String, dynamic> _$DownloadModelRequestDtoToJson(
  DownloadModelRequestDto instance,
) => <String, dynamic>{
  'model': instance.model,
  'quantization': ?instance.quantization,
};
