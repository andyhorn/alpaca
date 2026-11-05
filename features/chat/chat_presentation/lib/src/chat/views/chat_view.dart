import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../model_selection/model_selection.dart';
import '../bloc/chat.dart';
import 'chat_input.dart';
import 'message_bubble.dart';

/// The chat screen: conversation history, model picker, and composer.
class ChatView extends StatelessWidget {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        final bloc = context.read<ChatBloc>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Chat'),
            actions: [
              ModelSelector(
                models: [for (final model in state.models) model.name],
                selectedModel: state.selectedModel,
                enabled: !state.isSending,
                onSelected: (model) => bloc.add(ChatModelSelected(model)),
              ),
              if (state.messages.isNotEmpty)
                IconButton(
                  tooltip: 'Clear chat',
                  onPressed: () => bloc.add(const ChatCleared()),
                  icon: const Icon(Icons.delete_outline),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              if (state.error case final error?)
                _ErrorBanner(
                  message: error,
                  canRetry: !state.hasModels,
                  onRetry: () => bloc.add(const ChatStarted()),
                  onDismiss: () => bloc.add(const ChatErrorDismissed()),
                ),
              Expanded(child: _body(state)),
              ChatInput(
                enabled: state.canSend,
                hintText: state.hasModels
                    ? 'Send a message'
                    : 'No models available',
                onSubmitted: (text) => bloc.add(ChatMessageSubmitted(text)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(ChatState state) {
    if (state.isStarting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!state.hasModels) {
      return const _EmptyState(
        icon: Icons.dns_outlined,
        title: 'No models found',
        message:
            'Start an Ollama server and add a model, then retry to load them.',
      );
    }
    if (state.messages.isEmpty) {
      return const _EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Start a conversation',
        message: 'Pick a model and send your first message.',
      );
    }

    final messages = state.messages;
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final position = messages.length - 1 - index;
        final message = messages[position];
        return MessageBubble(
          message: message,
          isStreaming:
              state.isSending && index == 0 && message.role == Role.assistant,
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
    this.canRetry = false,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;
  final bool canRetry;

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
            if (canRetry)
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
            Icon(icon, size: 48, color: theme.colorScheme.outline),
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
