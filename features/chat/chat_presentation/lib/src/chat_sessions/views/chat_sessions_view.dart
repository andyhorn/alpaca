import 'package:chat_domain/chat_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:uuid/uuid.dart';

import '../bloc/chat_sessions.dart';
import 'chat_session_card.dart';
import 'chat_session_delete.dart';

/// The chat sessions screen: the stored conversations, a new-chat action,
/// and confirm-first deletion.
class ChatSessionsView extends StatelessWidget {
  const ChatSessionsView({super.key, required this.onOpenSession});

  final ValueChanged<String> onOpenSession;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatSessionsBloc, ChatSessionsState>(
      builder: (context, state) {
        final bloc = context.read<ChatSessionsBloc>();
        return Scaffold(
          appBar: AppBar(title: const Text('Chat')),
          body: Column(
            children: [
              if (state.error case final error?)
                _ErrorBanner(
                  message: error,
                  onRetry: () => bloc.add(const ChatSessionsLoadRequested()),
                  onDismiss: () => bloc.add(const ChatSessionsErrorDismissed()),
                ),
              Expanded(child: _body(state, bloc)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => onOpenSession(const Uuid().v4()),
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('New chat'),
          ),
        );
      },
    );
  }

  Widget _body(ChatSessionsState state, ChatSessionsBloc bloc) {
    if (state.isLoading && state.sessions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.sessions.isEmpty) {
      return const _EmptyState(
        icon: Icons.forum_outlined,
        title: 'No chats yet',
        message: 'Start a new conversation.',
      );
    }
    return ListView.builder(
      itemCount: state.sessions.length,
      itemBuilder: (context, index) {
        final session = state.sessions[index];
        return ChatSessionCard(
          session: session,
          onOpen: () => onOpenSession(session.id),
          onDelete: () => _confirmDelete(context, bloc, session),
        );
      },
    );
  }

  /// Delete is confirm-first: only a confirmed dialog dispatches.
  Future<void> _confirmDelete(
    BuildContext context,
    ChatSessionsBloc bloc,
    ChatSession session,
  ) async {
    final confirmed = await ChatSessionDelete.show(context, session);
    if (confirmed) bloc.add(ChatSessionDeleteConfirmed(session.id));
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: onDismiss,
              icon: Icon(Icons.close, color: colors.onErrorContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: AppColors.getTextTertiaryColor(theme.brightness),
            ),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
