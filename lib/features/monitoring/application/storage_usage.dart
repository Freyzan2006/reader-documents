import 'package:reader_documents/features/documents/data/models/document_file.dart';

class FormatUsage {
  const FormatUsage({
    required this.types,
    required this.bytes,
    required this.count,
  });

  final List<DocumentType> types;
  final int bytes;
  final int count;

  bool get isFolded => types.length > 1;

  FormatUsage merge(FormatUsage other) => FormatUsage(
    types: [...types, ...other.types],
    bytes: bytes + other.bytes,
    count: count + other.count,
  );
}

class StorageUsage {
  const StorageUsage._({required this.formats, required this.cacheBytes});

  factory StorageUsage.from(
    List<DocumentFile> documents, {
    required int cacheBytes,
  }) {
    final bytes = <DocumentType, int>{};
    final counts = <DocumentType, int>{};
    for (final file in documents) {
      bytes[file.type] = (bytes[file.type] ?? 0) + file.sizeBytes;
      counts[file.type] = (counts[file.type] ?? 0) + 1;
    }
    final formats = [
      for (final type in bytes.keys)
        FormatUsage(types: [type], bytes: bytes[type]!, count: counts[type]!),
    ]..sort(_bySizeDescending);
    return StorageUsage._(
      formats: List.unmodifiable(formats),
      cacheBytes: cacheBytes,
    );
  }

  final List<FormatUsage> formats;
  final int cacheBytes;

  int get documentsBytes =>
      formats.fold(0, (sum, format) => sum + format.bytes);

  int get documentCount => formats.fold(0, (sum, format) => sum + format.count);

  int get totalBytes => documentsBytes + cacheBytes;

  bool get isEmpty => formats.isEmpty;

  double shareOf(FormatUsage format) =>
      documentsBytes == 0 ? 0 : format.bytes / documentsBytes;

  List<FormatUsage> slices({int maxSlices = 6}) {
    if (formats.length <= maxSlices) return formats;
    final kept = formats.take(maxSlices - 1).toList();
    final folded = formats.skip(maxSlices - 1).reduce((a, b) => a.merge(b));
    return List.unmodifiable([...kept, folded]);
  }

  static int _bySizeDescending(FormatUsage a, FormatUsage b) {
    final bySize = b.bytes.compareTo(a.bytes);
    if (bySize != 0) return bySize;
    return a.types.first.index.compareTo(b.types.first.index);
  }
}
