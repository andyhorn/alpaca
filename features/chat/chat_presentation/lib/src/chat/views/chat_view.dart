import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../model_selection/model_selection.dart';
import '../bloc/chat.dart';
import 'chat_input.dart';
import 'message_bubble.dart';

/// The chat screen: conversation history, model picker, and composer.
class ChatView extends StatelessWidget {
  const ChatView({super.key, this.onNewChat});

  /// Opens a fresh conversation; when null the new-chat action is hidden.
  final VoidCallback? onNewChat;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        final bloc = context.read<ChatBloc>();
        return Scaffold(
          appBar: AppBar(
            title: Text(state.title),
            actions: [
              ModelSelector(
                models: state.models,
                selectedModel: state.selectedModel,
                enabled: !state.isSending,
                onSelected: (model) => bloc.add(ChatModelSelected(model)),
              ),
              if (onNewChat case final newChat?)
                IconButton(
                  tooltip: 'New chat',
                  onPressed: newChat,
                  icon: const Icon(Icons.add_comment_outlined),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              if (state.modelFallbackNote case final note?)
                _FallbackBanner(
                  message: note,
                  onDismiss: () =>
                      bloc.add(const ChatModelFallbackNoteDismissed()),
                ),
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
        message: 'Start your server and add a model, then retry to load them.',
      );
    }
    if (state.messages.isEmpty) {
      return const _EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Start a conversation',
        message: 'Pick a model and send your first message.',
      );
    }

    final transcript = _Transcript(state.messages);
    final turns = transcript.turns;
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      itemCount: turns.length,
      itemBuilder: (context, index) {
        final turn = turns[turns.length - 1 - index];
        final isLatest = index == 0;
        return MessageBubble.turn(
          messages: turn,
          toolResults: {
            for (final message in turn) ...transcript.resultsFor(message),
          },
          isStreaming:
              state.isSending && isLatest && turn.last.role == Role.assistant,
        );
      },
    );
  }
}

/// Pairs each tool call with its result so a call and its output render in
/// one bubble; tool messages answering a known call are not shown on their own.
/// Consecutive assistant and tool messages then group into one turn, so a reply
/// that calls tools reads as a single bubble.
class _Transcript {
  _Transcript(List<Message> messages) {
    final callIds = {
      for (final message in messages)
        for (final call in message.toolCalls ?? const <ToolCall>[]) call.id,
    };
    for (final message in messages) {
      final results = message.role == Role.tool
          ? message.toolResults ?? const <ToolResult>[]
          : const <ToolResult>[];
      final answered = results.where((r) => callIds.contains(r.toolCallId));
      for (final result in answered) {
        _results[result.toolCallId] = result.content;
      }
      final isPaired = results.isNotEmpty && answered.length == results.length;
      if (!isPaired) visible.add(message);
    }
  }

  final visible = <Message>[];

  /// [visible] grouped into bubbles: each user or system message stands alone,
  /// and each run of assistant and tool messages forms one turn.
  late final List<List<Message>> turns = _groupTurns(visible);
  final _results = <String, String>{};

  static List<List<Message>> _groupTurns(List<Message> messages) {
    final turns = <List<Message>>[];
    for (final message in messages) {
      final continuesTurn =
          turns.isNotEmpty &&
          _isReply(message) &&
          _isReply(turns.last.last);
      if (continuesTurn) {
        turns.last.add(message);
      } else {
        turns.add([message]);
      }
    }
    return turns;
  }

  static bool _isReply(Message message) =>
      message.role == Role.assistant || message.role == Role.tool;

  Map<String, String> resultsFor(Message message) => {
    for (final call in message.toolCalls ?? const <ToolCall>[])
      if (_results[call.id] case final result?) call.id: result,
  };
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: colors.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: onDismiss,
              icon: Icon(Icons.close, color: colors.onSecondaryContainer),
            ),
          ],
        ),
      ),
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
