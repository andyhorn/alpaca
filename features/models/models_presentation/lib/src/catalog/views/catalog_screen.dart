import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../models/bloc/models.dart';
import '../../models/views/number_format.dart';
import '../bloc/catalog.dart';
import 'quantization_picker.dart';

/// Searches Hugging Face for GGUF models and pulls one to the server.
///
/// Needs the models screen's [ModelsBloc] above it: a picked quantization is
/// pulled there, so progress shows on the models screen this one returns to.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key, required this.repository});

  final ModelCatalogRepository repository;

  /// Pushes the screen over [context], sharing its [ModelsBloc].
  static Future<void> open(
    BuildContext context, {
    required ModelCatalogRepository repository,
  }) {
    final modelsBloc = context.read<ModelsBloc>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: modelsBloc,
          child: CatalogScreen(repository: repository),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CatalogBloc(
        searchCatalog: SearchCatalog(repository),
        listQuantizations: ListCatalogQuantizations(repository),
      ),
      child: const CatalogView(),
    );
  }
}

class CatalogView extends StatelessWidget {
  const CatalogView({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.read<CatalogBloc>();
    final isPulling = context.select<ModelsBloc, bool>(
      (bloc) => bloc.state.isPulling,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Browse Hugging Face')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.mdLg,
              AppSpacing.md,
              AppSpacing.mdLg,
              AppSpacing.sm,
            ),
            child: TextField(
              key: const Key('catalog-search-field'),
              autofocus: true,
              style: Theme.of(context).textTheme.bodyMedium,
              textInputAction: TextInputAction.search,
              onChanged: (query) => catalog.add(CatalogQueryChanged(query)),
              onSubmitted: (query) =>
                  catalog.add(CatalogSearchSubmitted(query)),
              decoration: AppInputDecorations.outlined(
                Theme.of(context).colorScheme,
                hintText: 'Search GGUF models, e.g. qwen3',
                prefixIcon: const Icon(Icons.search, size: 20),
              ),
            ),
          ),
          if (isPulling) const _PullActiveNote(),
          const Expanded(child: _Results()),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogBloc, CatalogState>(
      builder: (context, state) {
        if (!state.hasQuery) {
          return const _Message(
            icon: Icons.travel_explore,
            title: 'Find a model',
            message:
                'Search Hugging Face for GGUF models, then pick a '
                'quantization to pull to this server.',
          );
        }
        if (state.isSearching && state.results.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.searchError case final error?) {
          return _Message(
            icon: Icons.cloud_off,
            title: 'Search failed',
            message: error,
            action: TextButton(
              onPressed: () => context.read<CatalogBloc>().add(
                CatalogSearchSubmitted(state.query),
              ),
              child: const Text('Retry'),
            ),
          );
        }
        if (state.results.isEmpty) {
          return _Message(
            icon: Icons.search_off,
            title: 'No matches',
            message: 'No GGUF models match "${state.query.trim()}".',
          );
        }
        return Column(
          children: [
            if (state.isSearching) const LinearProgressIndicator(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  0,
                  AppSpacing.sm,
                  AppSpacing.mdLg,
                ),
                itemCount: state.results.length,
                itemBuilder: (context, index) =>
                    _ResultTile(model: state.results[index]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.model});

  final CatalogModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slash = model.id.indexOf('/');
    final author = slash < 0 ? null : model.id.substring(0, slash);
    final name = slash < 0 ? model.id : model.id.substring(slash + 1);
    final details = [
      ?author,
      '${formatCompactCount(model.downloads)} downloads',
      '${formatCompactCount(model.likes)} likes',
      ?model.task,
    ].join(' · ');
    return ListTile(
      key: ValueKey('catalog-result-${model.id}'),
      title: Text(name, style: theme.textTheme.titleSmall),
      subtitle: Text(
        details,
        style: theme.textTheme.bodySmall?.copyWith(
          color: AppColors.getTextSecondaryColor(theme.brightness),
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _pick(context),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final catalog = context.read<CatalogBloc>();
    final modelsBloc = context.read<ModelsBloc>();
    catalog.add(CatalogRepoOpened(model.id));
    final picked = await QuantizationPicker.show(
      context,
      repoId: model.id,
      catalog: catalog,
      modelsBloc: modelsBloc,
    );
    if (picked == null || !context.mounted) return;
    modelsBloc.add(CatalogPullRequested(model.id, quantization: picked.label));
    // Back to the models screen, which shows the pull's progress.
    Navigator.of(context).pop();
  }
}

class _PullActiveNote extends StatelessWidget {
  const _PullActiveNote();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mdLg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(Icons.downloading, color: colors.onSecondaryContainer),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'A pull is running. You can browse, but pulling another '
                'model waits until it finishes.',
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: AppColors.getTextTertiaryColor(theme.brightness),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
