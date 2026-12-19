import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/monitoring/application/storage_usage.dart';

DocumentFile _file(String name, int size) => DocumentFile(
  path: '/library/$name',
  name: name,
  type: DocumentType.fromPath(name),
  sizeBytes: size,
  modifiedAt: DateTime(2026),
);

void main() {
  test('groups space by format, largest first, with shares and cache', () {
    final usage = StorageUsage.from([
      _file('a.pdf', 300),
      _file('b.pdf', 100),
      _file('c.docx', 500),
      _file('d.md', 100),
    ], cacheBytes: 50);

    expect(usage.formats.map((format) => format.types.single), [
      DocumentType.docx,
      DocumentType.pdf,
      DocumentType.markdown,
    ]);
    expect(usage.formats[1].count, 2);
    expect(usage.documentsBytes, 1000);
    expect(usage.totalBytes, 1050);
    expect(usage.shareOf(usage.formats.first), 0.5);
  });

  test('folds the smallest formats into one slice past the limit', () {
    final usage = StorageUsage.from([
      _file('a.pdf', 600),
      _file('b.docx', 500),
      _file('c.md', 400),
      _file('d.txt', 300),
      _file('e.djvu', 200),
    ], cacheBytes: 0);

    final slices = usage.slices(maxSlices: 3);

    expect(slices, hasLength(3));
    expect(slices.last.isFolded, isTrue);
    expect(slices.last.types, [
      DocumentType.markdown,
      DocumentType.plainText,
      DocumentType.djvu,
    ]);
    expect(slices.last.bytes, 900);
    expect(slices.last.count, 3);
  });
}
