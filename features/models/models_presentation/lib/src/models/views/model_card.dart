import 'package:flutter/material.dart';
import 'package:models_domain/models_domain.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:utils/utils.dart';

import 'byte_format.dart';
import 'number_format.dart';

/// One model on the server: its details, a delete action when the backend
/// supports one, and load actions plus a row per loaded instance when it can
/// manage loading.
class ModelCard extends StatelessWidget {
  const ModelCard({
    super.key,
    required this.model,
    this.onDelete,
    this.isDeleting = false,
    this.onLoad,
    this.onUnload,
    this.onChangeContext,
    this.busyKeys = const {},
  });

  final OllamaModel model;

  /// Called to delete the model; null hides the action.
  final VoidCallback? onDelete;

  /// Whether a confirmed delete for this model is in flight.
  final bool isDeleting;

  /// Called to load the model; null hides the action.
  final VoidCallback? onLoad;

  /// Called to unload an instance; null hides the instance rows.
  final ValueChanged<ModelInstance>? onUnload;

  /// Called to change an instance's context length; null hides the action.
  final ValueChanged<ModelInstance>? onChangeContext;

  /// Model names and instance ids with an action in flight.
  final Set<String> busyKeys;

  @override
  Widget build(BuildContext context) {
    final canLoad = onLoad != null && model.instances.isEmpty;
    final showInstances = onUnload != null && model.instances.isNotEmpty;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mdLg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ModelCardInfo(
                    title: _title,
                    subtitle: _subtitle,
                    details: _detailsLine,
                    meta: _metaLine,
                  ),
                ),
                if (isDeleting || onDelete != null || canLoad)
                  _ModelCardTrailing(
                    isDeleting: isDeleting,
                    onDelete: onDelete,
                    onLoad: canLoad ? onLoad : null,
                    isLoading: busyKeys.contains(model.name),
                  ),
              ],
            ),
            if (onUnload case final unload? when showInstances)
              for (final instance in model.instances)
                _InstanceRow(
                  instance: instance,
                  modelName: model.name,
                  maxContextLength: model.maxContextLength,
                  isBusy: busyKeys.contains(instance.id),
                  onUnload: () => unload(instance),
                  onChangeContext: switch (onChangeContext) {
                    final change? => () => change(instance),
                    null => null,
                  },
                ),
          ],
        ),
      ),
    );
  }

  /// "llama · 8B · Q4_K_M" for whatever details the server reported.
  String? get _detailsLine {
    final details = model.details;
    if (details == null) return null;
    final parts = [
      if (details.family case final family? when family.isNotEmpty) family,
      if (details.parameterSize case final parameterSize?
          when parameterSize.isNotEmpty)
        parameterSize,
      if (details.quantizationLevel case final quantization?
          when quantization.isNotEmpty)
        quantization,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "4.0 GB · updated 2026-11-01", or "4.0 GB" with no date.
  String get _metaLine {
    final size = formatByteSize(model.size);
    if (model.modifiedAt?.toLocal() case final modified?) {
      final month = modified.month.toString().padLeft(2, '0');
      final day = modified.day.toString().padLeft(2, '0');
      final date = '${modified.year}-$month-$day';
      return '$size · updated $date';
    }
    return size;
  }

  /// The display name when available, or the fallback title.
  String get _title {
    final displayName = model.displayName;
    // If display name is provided and different from raw ID, use it as title
    if (displayName case final name? when name != model.name) {
      return name;
    }

    // Fallback: show a user-friendly title from details if available
    final details = model.details;
    if (details case final d?) {
      // Try to build a readable name from family and parameter size
      if (d.family case final family? when family.isNotEmpty) {
        if (d.parameterSize case final size?) {
          return '${family.capitalize()} $size';
        }
        return family;
      }
    }

    // Last resort: show the display name if available, otherwise model ID
    return displayName ?? model.name;
  }

  /// Subtitle: full model ID and quantization.
  String? get _subtitle {
    final parts = <String>[
      model.model,
    ];

    if (model.details?.quantizationLevel case final quant?) {
      parts.add('· ${_formatQuantization(quant)}');
    }

    return parts.join(' ');
  }

  String _formatQuantization(String quant) {
    // Add "UD-" prefix if LM Studio style (undocumented, but seen in practice)
    if (quant.startsWith('Q') && !quant.contains('-')) {
      return 'UD-$quant';
    }
    return quant;
  }
}

/// The memory icon with the model's title, subtitle, details and meta lines.
class _ModelCardInfo extends StatelessWidget {
  const _ModelCardInfo({
    required this.title,
    required this.subtitle,
    required this.details,
    required this.meta,
  });

  final String title;
  final String? subtitle;
  final String? details;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.memory_outlined,
          color: AppColors.getTextTertiaryColor(brightness),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.getTextPrimaryColor(brightness),
                ),
              ),
              if (subtitle case final subtitle?) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.getTextSecondaryColor(brightness),
                  ),
                ),
              ],
              if (details case final details?) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  details,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.getTextSecondaryColor(brightness),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(
                meta,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.getTextTertiaryColor(brightness),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The load button and the delete button, each hidden when its callback is
/// null, with a spinner in place of whichever action is in flight.
class _ModelCardTrailing extends StatelessWidget {
  const _ModelCardTrailing({
    required this.isDeleting,
    required this.onDelete,
    required this.onLoad,
    required this.isLoading,
  });

  final bool isDeleting;
  final VoidCallback? onDelete;
  final VoidCallback? onLoad;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLoading)
          const _ActionSpinner()
        else if (onLoad case final load?)
          TextButton(onPressed: load, child: const Text('Load')),
        if (isDeleting)
          const _ActionSpinner()
        else if (onDelete != null)
          IconButton(
            tooltip: 'Delete model',
            iconSize: 20,
            color: AppColors.getTextSecondaryColor(
              Theme.of(context).brightness,
            ),
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
          ),
      ],
    );
  }
}

/// One loaded instance of a model, with unload and change-context actions.
class _InstanceRow extends StatelessWidget {
  const _InstanceRow({
    required this.instance,
    required this.modelName,
    required this.maxContextLength,
    required this.isBusy,
    required this.onUnload,
    required this.onChangeContext,
  });

  final ModelInstance instance;
  final String modelName;
  final int? maxContextLength;
  final bool isBusy;
  final VoidCallback onUnload;
  final VoidCallback? onChangeContext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryColor = AppColors.getTextSecondaryColor(theme.brightness);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _status,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              if (instance.id != modelName)
                Text(
                  instance.id,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondaryColor,
                  ),
                ),
            ],
          ),
        ),
        if (isBusy)
          const _ActionSpinner()
        else ...[
          if (onChangeContext case final change?)
            IconButton(
              tooltip: 'Change context length',
              iconSize: 20,
              color: secondaryColor,
              icon: const Icon(Icons.tune),
              onPressed: change,
            ),
          IconButton(
            tooltip: 'Unload',
            iconSize: 20,
            color: secondaryColor,
            icon: const Icon(Icons.eject_outlined),
            onPressed: onUnload,
          ),
        ],
      ],
    );
  }

  /// "Loaded · 8,192 of 262,144", dropping whatever the server did not say.
  String get _status {
    final context = instance.contextLength;
    final max = maxContextLength;
    return switch ((context, max)) {
      (final length?, final cap?) =>
        'Loaded · ${formatCount(length)} of ${formatCount(cap)}',
      (final length?, null) => 'Loaded · ${formatCount(length)}',
      (null, _) => 'Loaded',
    };
  }
}

class _ActionSpinner extends StatelessWidget {
  const _ActionSpinner();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(12),
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
