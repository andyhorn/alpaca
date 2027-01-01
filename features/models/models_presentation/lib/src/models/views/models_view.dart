import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../catalog/views/catalog_screen.dart';
import '../bloc/models.dart';
import 'empty_state.dart';
import 'model_card.dart';
import 'model_delete_dialog.dart';
import 'model_load_dialog.dart';
import 'model_pull_bar.dart';
import 'pull_progress.dart';

/// The models screen, top to bottom: error banner, pull bar, search field,
/// active pull progress, and the filtered model list.
class ModelsView extends StatelessWidget {
  const ModelsView({super.key, this.catalogRepository});

  /// Where the browse button searches; the button is hidden when null.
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
              if (catalogRepository case final catalog?)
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
              ModelPullBar(
                enabled: !state.isPulling,
                onPull: (name) => bloc.add(PullRequested(name)),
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
              if (state.activePull case final pull?)
                PullProgressView(pull: pull),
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
      return EmptyState(
        icon: Icons.dns_outlined,
        title: 'No models on this server',
        message: catalogRepository == null
            ? 'Pull a model by name above, or check the server address on '
                  'the Servers screen.'
            : 'Pull a model by name above, or browse Hugging Face '
                  'with the button in the top bar.',
      );
    }
    final models = state.filteredModels;
    if (models.isEmpty) {
      return EmptyState(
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
        return ModelCard(
          model: model,
          busyKeys: state.busy,
          onLoad: () => _promptLoad(context, bloc, model),
          onUnload: (instance) => bloc.add(ModelUnloadRequested(instance.id)),
          onChangeContext: (instance) =>
              _promptChange(context, bloc, model, instance),
          onDelete: () => _promptDelete(context, bloc, model),
        );
      },
    );
  }

  Future<void> _promptLoad(
    BuildContext context,
    ModelsBloc bloc,
    Model model,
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

  Future<void> _promptDelete(
    BuildContext context,
    ModelsBloc bloc,
    Model model,
  ) async {
    final confirmed = await ModelDeleteDialog.show(context, model.name);
    if (confirmed) bloc.add(ModelDeleteRequested(model.name));
  }

  Future<void> _promptChange(
    BuildContext context,
    ModelsBloc bloc,
    Model model,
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
