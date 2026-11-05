import 'package:json_annotation/json_annotation.dart';

part 'server_profile.g.dart';

/// A saved Ollama server connection: a user-chosen [name] and the absolute
/// http(s) [url] of the server.
///
/// [id] is minted in the data layer (uuid v4); [addedAt] records when the
/// profile was created.
@JsonSerializable()
class ServerProfile {
  final String id;
  final String name;
  final String url;
  final DateTime addedAt;

  const ServerProfile({
    required this.id,
    required this.name,
    required this.url,
    required this.addedAt,
  });

  factory ServerProfile.fromJson(Map<String, dynamic> json) =>
      _$ServerProfileFromJson(json);
  Map<String, dynamic> toJson() => _$ServerProfileToJson(this);

  ServerProfile copyWith({
    String? id,
    String? name,
    String? url,
    DateTime? addedAt,
  }) {
    return ServerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
