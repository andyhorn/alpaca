import 'package:flutter/material.dart';
import 'package:models_domain/models_domain.dart';

import 'byte_format.dart';

/// One model on the server: its details plus a delete action when the
/// backend supports one.
class ModelCard extends StatelessWidget {
  const ModelCard({
    super.key,
    required this.model,
    this.onDelete,
    this.isDeleting = false,
  });

  final OllamaModel model;

  /// Called to delete the model; null hides the action.
  final VoidCallback? onDelete;

  /// Whether a confirmed delete for this model is in flight.
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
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
        trailing: isDeleting || onDelete != null
            ? _ModelCardTrailing(isDeleting: isDeleting, onDelete: onDelete)
            : null,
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

/// The delete spinner while a delete is in flight, otherwise the delete
/// button.
class _ModelCardTrailing extends StatelessWidget {
  const _ModelCardTrailing({required this.isDeleting, required this.onDelete});

  final bool isDeleting;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    if (isDeleting) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip: 'Delete model',
      icon: const Icon(Icons.delete_outline),
      onPressed: onDelete,
    );
  }
}
