import 'package:hugging_face_client/hugging_face_client.dart';
import 'package:models_domain/models_domain.dart';

/// Maps Hugging Face responses to catalog models.
abstract final class CatalogMapper {
  static CatalogModel modelFromDto(HfModelDto dto) => CatalogModel(
    id: dto.id,
    downloads: dto.downloads,
    likes: dto.likes,
    task: dto.pipelineTag,
    createdAt: dto.createdAt,
  );

  /// Groups a repo's GGUF files into quantizations, smallest first.
  ///
  /// Shards of one model (`-00001-of-00002`) are summed into one entry.
  /// Vision projectors (`mmproj-*`), draft models (`mtp-*`) and importance
  /// matrices are not models on their own and are skipped. A GGUF file with
  /// no recognisable quantization in its name is skipped too.
  ///
  /// A quantization is flagged when a draft model carries the same label.
  static List<CatalogQuantization> quantizationsFromFiles(
    Iterable<HfFileDto> files,
  ) {
    final sizes = <String, int>{};
    final counts = <String, int>{};
    final draftLabels = <String>{};
    for (final file in files) {
      if (!file.isFile) continue;
      if (draftQuantizationLabel(file.path) case final draftLabel?) {
        draftLabels.add(draftLabel);
        continue;
      }
      final label = quantizationLabel(file.path);
      if (label == null) continue;
      sizes[label] = (sizes[label] ?? 0) + file.size;
      counts[label] = (counts[label] ?? 0) + 1;
    }
    return [
      for (final label in sizes.keys)
        CatalogQuantization(
          label: label,
          sizeBytes: sizes[label]!,
          fileCount: counts[label]!,
          hasDraftFile: draftLabels.contains(label),
        ),
    ]..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
  }

  /// The quantization named in a GGUF file [path], e.g. `Q4_K_M` from
  /// `Qwen3-4B-Q4_K_M.gguf` or `UD-Q4_K_XL` from `Qwen3-4B-UD-Q4_K_XL.gguf`.
  /// When the file name has none, the folder it sits in is tried, for repos
  /// that store shards as `Q8_0/model-00001-of-00002.gguf`.
  ///
  /// Labels are upper-cased, so `q4_k_m` and `Q4_K_M` files group as one
  /// quantization and servers receive the tag as it is usually written.
  ///
  /// Null for non-GGUF files, auxiliary files, and paths with no
  /// quantization.
  static String? quantizationLabel(String path) {
    final lower = path.split('/').last.toLowerCase();
    if (!lower.endsWith('.gguf')) return null;
    if (lower.startsWith('mmproj') ||
        lower.startsWith('mtp-') ||
        lower.contains('imatrix')) {
      return null;
    }
    return _labelIn(path);
  }

  /// The quantization named in the draft model (`mtp-*`) file at [path],
  /// found the same way as in [quantizationLabel]. Null for any other file and
  /// for imatrix files.
  static String? draftQuantizationLabel(String path) {
    final lower = path.split('/').last.toLowerCase();
    if (!lower.endsWith('.gguf') || !lower.startsWith('mtp-')) return null;
    if (lower.contains('imatrix')) return null;
    return _labelIn(path);
  }

  static String? _labelIn(String path) {
    final segments = path.split('/');
    final name = segments.last;
    final stem = name
        .substring(0, name.length - '.gguf'.length)
        .replaceFirst(_shardSuffix, '');
    final folder = segments.length > 1 ? segments[segments.length - 2] : '';
    final label =
        _quantization.firstMatch(stem)?.group(1) ??
        _quantization.firstMatch(folder)?.group(1);
    return label?.toUpperCase();
  }

  static final _shardSuffix = RegExp(r'-\d{5}-of-\d{5}$');

  static final _quantization = RegExp(
    r'(?:^|[-_.])((?:UD-)?(?:I?Q\d+(?:_[A-Z0-9]+)*|BF16|F16|F32|MXFP4(?:_[A-Z0-9]+)*))$',
    caseSensitive: false,
  );
}
