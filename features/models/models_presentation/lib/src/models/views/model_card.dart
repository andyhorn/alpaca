import 'package:flutter/material.dart';
import 'package:models_domain/models_domain.dart';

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
    final theme = Theme.of(context);
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final canLoad = onLoad != null && model.instances.isEmpty;
    final showInstances = onUnload != null && model.instances.isNotEmpty;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.memory_outlined),
            title: Text(model.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_detailsLine case final details?)
                  Text(details, style: subtitleStyle),
                Text(_metaLine, style: subtitleStyle),
              ],
            ),
            trailing: isDeleting || onDelete != null || canLoad
                ? _ModelCardTrailing(
                    isDeleting: isDeleting,
                    onDelete: onDelete,
                    onLoad: canLoad ? onLoad : null,
                    isLoading: busyKeys.contains(model.name),
                  )
                : null,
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
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 72, right: 16),
      title: Text(_status, style: style),
      subtitle: instance.id == modelName
          ? null
          : Text(instance.id, style: style),
      trailing: isBusy
          ? const _ActionSpinner()
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onChangeContext case final change?)
                  IconButton(
                    tooltip: 'Change context length',
                    icon: const Icon(Icons.tune),
                    onPressed: change,
                  ),
                IconButton(
                  tooltip: 'Unload',
                  icon: const Icon(Icons.eject_outlined),
                  onPressed: onUnload,
                ),
              ],
            ),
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
