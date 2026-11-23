import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../models/bloc/models.dart';
import '../../models/views/byte_format.dart';
import '../bloc/catalog.dart';

/// Bottom sheet listing a repo's quantizations, smallest first. Resolves to
/// the picked one, or null when dismissed.
class QuantizationPicker extends StatelessWidget {
  const QuantizationPicker({super.key, required this.repoId});

  final String repoId;

  static Future<CatalogQuantization?> show(
    BuildContext context, {
    required String repoId,
    required CatalogBloc catalog,
    required ModelsBloc modelsBloc,
  }) {
    return showModalBottomSheet<CatalogQuantization>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: catalog),
          BlocProvider.value(value: modelsBloc),
        ],
        child: QuantizationPicker(repoId: repoId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPulling = context.select<ModelsBloc, bool>(
      (bloc) => bloc.state.isPulling,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(repoId, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pick a quantization. Smaller is faster and uses less '
                      'memory; larger is closer to the original model.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.getTextSecondaryColor(
                          theme.brightness,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(child: _body(context, state, isPulling)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, CatalogState state, bool isPulling) {
    if (state.openRepo != repoId || state.isLoadingQuantizations) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.quantizationsError case final error?) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error, textAlign: TextAlign.center),
            TextButton(
              onPressed: () =>
                  context.read<CatalogBloc>().add(CatalogRepoOpened(repoId)),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (state.quantizations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Text(
          'This repo has no GGUF model files to pull.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: AppSpacing.mdLg),
      itemCount: state.quantizations.length,
      itemBuilder: (context, index) {
        final quantization = state.quantizations[index];
        final notes = [
          if (quantization.isSharded)
            'Split into ${quantization.fileCount} files; not every server '
                'can pull split models.',
          if (quantization.hasDraftFile)
            'The repo also has a draft model with this label. The server '
                'may download it instead of the full model.',
        ];
        return ListTile(
          key: ValueKey('quantization-${quantization.label}'),
          enabled: !isPulling,
          leading: const Icon(Icons.download_outlined),
          title: Text(quantization.label),
          subtitle: notes.isEmpty ? null : Text(notes.join('\n')),
          trailing: Text(formatByteSize(quantization.sizeBytes)),
          onTap: () => Navigator.of(context).pop(quantization),
        );
      },
    );
  }
}
