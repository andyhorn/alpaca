import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../bloc/chat.dart';
import 'chat_view.dart';

/// Entry point for the chat feature: builds its bloc from [repository].
class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.repository,
    this.tools = const [],
    this.sessionId,
    this.onNewChat,
    this.resolveSystemPrompt,
  });

  final ChatRepository repository;

  /// Tools the model may call during a message turn.
  final List<ChatTool> tools;

  /// The conversation to open; a new one is minted when null.
  final String? sessionId;

  /// Opens a fresh conversation; when null the new-chat action is hidden.
  final VoidCallback? onNewChat;

  /// Resolves the system prompt for a model name; null sends none.
  final Future<String?> Function(String modelName)? resolveSystemPrompt;

  @override
  Widget build(BuildContext context) {
    final id = sessionId ?? const Uuid().v4();
    return BlocProvider(
      create: (context) => ChatBloc(
        sessionId: id,
        listModels: ListModels(repository),
        sendMessage: SendMessage(repository),
        selectModel: SelectModel(repository),
        getSelectedModel: GetSelectedModel(repository),
        saveSession: SaveChatSession(repository),
        getChatSession: GetChatSession(repository),
        deleteSession: DeleteChatSession(repository),
        tools: tools,
        resolveSystemPrompt: resolveSystemPrompt,
      )..add(const ChatStarted()),
      child: ChatView(
        onNewChat: onNewChat,
        getContextLength: GetContextLength(repository),
      ),
    );
  }
}
