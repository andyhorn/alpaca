import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../catalog/views/catalog_screen.dart';
import '../bloc/models.dart';
import 'delete_confirmation.dart';
import 'model_card.dart';
import 'model_load_dialog.dart';
import 'model_pull_bar.dart';
import 'pull_progress.dart';

/// The models screen: pull bar, search field, active pull progress, and the
/// filtered model list.
class ModelsView extends StatelessWidget {
  const ModelsView({super.key, this.catalogRepository});

  /// Where the browse button searches; the button is hidden when null or
  /// when the backend cannot pull.
  final ModelCatalogRepository? catalogRepository;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ModelsBloc, ModelsState>(
      builder: (context, state) {
        final bloc = context.read<ModelsBloc>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Models'),
            actions: [
              if (catalogRepository case final catalog?
                  when state.capabilities.canPull)
                IconButton(
                  key: const Key('browse-catalog-button'),
                  tooltip: 'Browse Hugging Face',
                  icon: const Icon(Icons.travel_explore),
                  onPressed: () =>
                      CatalogScreen.open(context, repository: catalog),
                ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: state.isLoading
                    ? null
                    : () => bloc.add(const ModelsLoadRequested()),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              if (state.error case final error?)
                _ErrorBanner(
                  message: error,
                  onRetry: () => bloc.add(const ModelsLoadRequested()),
                ),
              if (state.capabilities.canPull)
                ModelPullBar(
                  enabled: !state.isPulling,
                  onPull: (name) => bloc.add(PullRequested(name)),
                ),
              if (state.activePull case final pull?)
                PullProgressView(
                  pull: pull,
                  onCancel: state.capabilities.canCancelPull
                      ? () => bloc.add(const PullCancelled())
                      : null,
                ),
              if (state.models.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    style: Theme.of(context).textTheme.bodyMedium,
                    key: const Key('model-search-field'),
                    onChanged: (query) => bloc.add(ModelsSearchChanged(query)),
                    decoration: AppInputDecorations.outlined(
                      Theme.of(context).colorScheme,
                      hintText: 'Search models',
                      prefixIcon: const Icon(Icons.search, size: 20),
                    ),
                  ),
                ),
              Expanded(child: _body(context, state, bloc)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, ModelsState state, ModelsBloc bloc) {
    // Keep the list visible during a refresh; only a cold load spins.
    if (state.isLoading && state.models.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.models.isEmpty) {
      return _EmptyState(
        icon: Icons.dns_outlined,
        title: 'No models on this server',
        message: state.capabilities.canPull
            ? catalogRepository == null
                  ? 'Pull a model by name above, or check the server URL in '
                        'settings.'
                  : 'Pull a model by name above, or browse Hugging Face '
                        'with the button in the top bar.'
            : 'Add a model on the server itself, or check the server URL in '
                  'settings.',
      );
    }
    final models = state.filteredModels;
    if (models.isEmpty) {
      return _EmptyState(
        icon: Icons.search_off,
        title: 'No matches',
        message: 'No models match "${state.query}".',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: models.length,
      itemBuilder: (context, index) {
        final model = models[index];
        final canManageLoad = state.capabilities.canManageLoad;
        return ModelCard(
          model: model,
          isDeleting: state.deletingModel == model.name,
          onDelete: state.capabilities.canDelete
              ? () => _confirmDelete(context, bloc, model.name)
              : null,
          busyKeys: state.busy,
          onLoad: canManageLoad
              ? () => _promptLoad(context, bloc, model)
              : null,
          onUnload: canManageLoad
              ? (instance) => bloc.add(ModelUnloadRequested(instance.id))
              : null,
          onChangeContext: canManageLoad
              ? (instance) => _promptChange(context, bloc, model, instance)
              : null,
        );
      },
    );
  }

  Future<void> _promptLoad(
    BuildContext context,
    ModelsBloc bloc,
    OllamaModel model,
  ) async {
    final length = await ModelLoadDialog.show(
      context,
      modelName: model.name,
      initialContextLength:
          bloc.state.requestedContext[model.name] ?? _defaultContextLength,
      maxContextLength: model.maxContextLength,
    );
    if (length != null) bloc.add(ModelLoadRequested(model.name, length));
  }

  Future<void> _promptChange(
    BuildContext context,
    ModelsBloc bloc,
    OllamaModel model,
    ModelInstance instance,
  ) async {
    final length = await ModelLoadDialog.show(
      context,
      modelName: model.name,
      initialContextLength:
          instance.contextLength ??
          bloc.state.requestedContext[model.name] ??
          _defaultContextLength,
      maxContextLength: model.maxContextLength,
      confirmLabel: 'Reload',
    );
    if (length == null) return;
    bloc.add(
      ModelContextChangeRequested(
        modelName: model.name,
        instanceId: instance.id,
        contextLength: length,
      ),
    );
  }

  static const _defaultContextLength = 4096;

  /// Delete is confirm-first (D-5): only a confirmed dialog dispatches.
  Future<void> _confirmDelete(
    BuildContext context,
    ModelsBloc bloc,
    String modelName,
  ) async {
    final confirmed = await DeleteConfirmation.show(context, modelName);
    if (confirmed) bloc.add(ModelDeleteConfirmed(modelName));
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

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
