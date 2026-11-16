/// A model repository found by searching the catalog (Hugging Face).
class CatalogModel {
  const CatalogModel({
    required this.id,
    this.downloads = 0,
    this.likes = 0,
    this.task,
    this.createdAt,
  });

  /// The repository id, e.g. `unsloth/Qwen3-4B-GGUF`.
  final String id;

  /// Recent downloads, as the catalog reports them.
  final int downloads;

  final int likes;

  /// What the model does, e.g. `text-generation`.
  final String? task;

  final DateTime? createdAt;

  @override
  bool operator ==(Object other) =>
      other is CatalogModel &&
      other.id == id &&
      other.downloads == downloads &&
      other.likes == likes &&
      other.task == task &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, downloads, likes, task, createdAt);
}

/// One downloadable quantization of a [CatalogModel], e.g. `Q4_K_M`.
class CatalogQuantization {
  const CatalogQuantization({
    required this.label,
    required this.sizeBytes,
    this.fileCount = 1,
    this.hasDraftFile = false,
  });

  /// The quantization as named in the file, e.g. `Q4_K_M` or `UD-Q4_K_XL`.
  /// Backends receive it as-is, except that LM Studio gets it without a
  /// leading `UD-`.
  final String label;

  /// Total download size across all of its files.
  final int sizeBytes;

  /// How many files it is split into; more than one means a sharded model,
  /// which some servers cannot pull.
  final int fileCount;

  /// Whether the repo also holds a draft model (`mtp-*`) with this label.
  /// A server that picks the file from the label alone may download the
  /// draft model, which cannot chat, instead of the full one.
  final bool hasDraftFile;

  bool get isSharded => fileCount > 1;

  @override
  bool operator ==(Object other) =>
      other is CatalogQuantization &&
      other.label == label &&
      other.sizeBytes == sizeBytes &&
      other.fileCount == fileCount &&
      other.hasDraftFile == hasDraftFile;

  @override
  int get hashCode => Object.hash(label, sizeBytes, fileCount, hasDraftFile);

  @override
  String toString() =>
      'CatalogQuantization($label, $sizeBytes, $fileCount, $hasDraftFile)';
}
