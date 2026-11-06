// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discovered_server.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DiscoveredServer _$DiscoveredServerFromJson(Map<String, dynamic> json) =>
    DiscoveredServer(
      host: json['host'] as String,
      ip: json['ip'] as String?,
      discoveredAt: DateTime.parse(json['discoveredAt'] as String),
      isOllama: json['isOllama'] as bool? ?? false,
      version: json['version'] as String?,
      latency: json['latency'] == null
          ? null
          : Duration(microseconds: (json['latency'] as num).toInt()),
      error: json['error'] as String?,
    );

Map<String, dynamic> _$DiscoveredServerToJson(DiscoveredServer instance) =>
    <String, dynamic>{
      'host': instance.host,
      'ip': instance.ip,
      'discoveredAt': instance.discoveredAt.toIso8601String(),
      'isOllama': instance.isOllama,
      'version': instance.version,
      'latency': instance.latency?.inMicroseconds,
      'error': instance.error,
    };
