import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../bloc/servers.dart';

/// Shows the [SystemPromptSettingsDialog] for the server with [serverId].
///
/// Completes when the dialog is dismissed, so callers can reload any
/// in-memory copy of the server profiles.
Future<void> showSystemPromptSettingsDialog(
  BuildContext context, {
  required ServerRepository repository,
  required String serverId,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) =>
        SystemPromptSettingsDialog(repository: repository, serverId: serverId),
  );
}

/// Dialog for editing the global system prompt of one server.
///
/// Builds its bloc from [repository]; it needs no provider above it.
class SystemPromptSettingsDialog extends StatelessWidget {
  const SystemPromptSettingsDialog({
    super.key,
    required this.repository,
    required this.serverId,
  });

  /// Source of the saved prompts and where edits are persisted.
  final ServerRepository repository;

  /// The server whose global prompt is edited.
  final String serverId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SystemPromptSettingsBloc(
        serverId: serverId,
        getConfiguration: GetSystemPromptConfiguration(repository),
        updateConfiguration: UpdateSystemPromptConfiguration(repository),
      )..add(const SystemPromptSettingsLoaded()),
      child: const _SystemPromptSettingsFrame(),
    );
  }
}

class _SystemPromptSettingsFrame extends StatefulWidget {
  const _SystemPromptSettingsFrame();

  @override
  State<_SystemPromptSettingsFrame> createState() =>
      _SystemPromptSettingsFrameState();
}

class _SystemPromptSettingsFrameState
    extends State<_SystemPromptSettingsFrame> {
  final _controller = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onStateChanged(BuildContext context, SystemPromptSettingsState state) {
    if (!_seeded) {
      if (state.error != null) return;
      setState(() {
        _seeded = true;
        _controller.text = state.configuration.globalPrompt ?? '';
      });
      return;
    }
    if (!state.isSaving && !state.hasChanges && state.error == null) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SystemPromptSettingsBloc, SystemPromptSettingsState>(
      listenWhen: (previous, next) =>
          (!_seeded && previous.isLoading && !next.isLoading) ||
          (_seeded && previous.isSaving && !next.isSaving),
      listener: _onStateChanged,
      builder: (context, state) {
        final bloc = context.read<SystemPromptSettingsBloc>();
        final canSave = state.hasChanges && !state.isSaving;
        return AlertDialog(
          contentPadding: AppSpacing.dialogContent,
          title: const Text('System prompt'),
          content: SizedBox(
            width: 480,
            child: _SystemPromptSettingsBody(
              state: state,
              controller: _controller,
              isReady: _seeded,
              onChanged: (value) => bloc.add(GlobalPromptChanged(value)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: canSave
                  ? () => bloc.add(const SystemPromptSettingsSaved())
                  : null,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}

class _SystemPromptSettingsBody extends StatelessWidget {
  const _SystemPromptSettingsBody({
    required this.state,
    required this.controller,
    required this.isReady,
    required this.onChanged,
  });

  final SystemPromptSettingsState state;
  final TextEditingController controller;
  final bool isReady;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showSpinner = state.isLoading || (!isReady && state.error == null);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Applies to chats on this server while it is the active server.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (showSpinner)
            const Center(child: CircularProgressIndicator())
          else if (isReady)
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: controller,
              onChanged: onChanged,
              enabled: !state.isSaving,
              maxLines: 5,
              buildCounter:
                  (
                    context, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => Text(
                    '$currentLength / $maxLength',
                    style: Theme.of(context).inputDecorationTheme.helperStyle,
                  ),
              maxLength: SystemPromptConfiguration.maxPromptLength,
              decoration: AppInputDecorations.outlined(
                theme.colorScheme,
                isDense: false,
                labelText: 'Global system prompt',
              ),
            ),
          if (state.error case final error?) ...[
            const SizedBox(height: 12),
            Text(error, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ],
      ),
    );
  }
}
