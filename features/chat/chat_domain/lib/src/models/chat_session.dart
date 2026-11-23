import 'message.dart';

import 'package:clock/clock.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:patch/patch.dart';

part 'chat_session.g.dart';

enum ChatStatus {
  active('active'),
  archived('archived'),
  deleted('deleted');

  const ChatStatus(this.value);
  final String value;
}

@JsonSerializable()
class ChatSession {
  final String id;
  final String model;
  final String title;
  final List<Message> messages;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final ChatStatus status;
  /// The LM Studio server this conversation belongs to; null on legacy
  /// sessions (treated as belonging to the current server).
  final String? serverUrl;

  const ChatSession({
    required this.id,
    required this.model,
    required this.title,
    required this.messages,
    required this.createdAt,
    this.updatedAt,
    this.status = ChatStatus.active,
    this.serverUrl,
  });

  factory ChatSession.fromJson(Map<String, dynamic> json) => _$ChatSessionFromJson(json);
  Map<String, dynamic> toJson() => _$ChatSessionToJson(this);

  ChatSession copyWith({
    String? id,
    String? model,
    String? title,
    List<Message>? messages,
    DateTime? createdAt,
    Patch<DateTime?> updatedAt = const Unchanged(),
    ChatStatus? status,
    Patch<String?> serverUrl = const Unchanged(),
  }) {
    return ChatSession(
      id: id ?? this.id,
      model: model ?? this.model,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt.resolve(this.updatedAt),
      status: status ?? this.status,
      serverUrl: serverUrl.resolve(this.serverUrl),
    );
  }

  ChatSession addMessage(Message message) {
    return copyWith(
      messages: [...messages, message],
      updatedAt: Value<DateTime?>(clock.now()),
    );
  }

  ChatSession archive() {
    return copyWith(status: ChatStatus.archived);
  }

  String get summary => messages.isEmpty ? 'New chat' : messages.first.content;
}
