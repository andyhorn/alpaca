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
  });

  /// The quantization as named in the file, e.g. `Q4_K_M` or `UD-Q4_K_XL`.
  /// Backends receive it as-is.
  final String label;

  /// Total download size across all of its files.
  final int sizeBytes;

  /// How many files it is split into; more than one means a sharded model,
  /// which some servers cannot pull.
  final int fileCount;

  bool get isSharded => fileCount > 1;

  @override
  bool operator ==(Object other) =>
      other is CatalogQuantization &&
      other.label == label &&
      other.sizeBytes == sizeBytes &&
      other.fileCount == fileCount;

  @override
  int get hashCode => Object.hash(label, sizeBytes, fileCount);

  @override
  String toString() => 'CatalogQuantization($label, $sizeBytes, $fileCount)';
}
