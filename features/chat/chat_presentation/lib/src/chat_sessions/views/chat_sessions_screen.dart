import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/chat_sessions.dart';
import 'chat_sessions_view.dart';

/// Entry point for the chat sessions list: builds its bloc from
/// [repository].
class ChatSessionsScreen extends StatelessWidget {
  const ChatSessionsScreen({
    super.key,
    required this.repository,
    required this.onOpenSession,
  });

  final ChatRepository repository;

  /// Opens the conversation with the given session id.
  final ValueChanged<String> onOpenSession;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatSessionsBloc(
        getChatHistory: GetChatHistory(repository),
        deleteChatSession: DeleteChatSession(repository),
      )..add(const ChatSessionsLoadRequested()),
      child: ChatSessionsView(onOpenSession: onOpenSession),
    );
  }
}
