import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:reader_documents/core/storage/directory_file_store.dart';

import '../models/document_file.dart';

class DocumentsRepository extends DirectoryFileStore {
  const DocumentsRepository();

  static const _allowedExtensions = {'pdf', 'docx', 'djvu'};

  @override
  String get directoryName => 'documents';

  Future<List<DocumentFile>> list() async {
    final dir = await resolveDirectory();
    final entries = await dir.list().toList();
    final files = <DocumentFile>[];

    for (final entry in entries) {
      if (entry is! File) continue;

      final extension = p
          .extension(entry.path)
          .replaceFirst('.', '')
          .toLowerCase();
      if (!_allowedExtensions.contains(extension)) continue;

      final stat = await entry.stat();
      files.add(
        DocumentFile(
          path: entry.path,
          name: p.basename(entry.path),
          type: documentTypeFromExtension(extension),
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
        ),
      );
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  /// Copies [sourcePath] into the library. With [uniqueName] an existing
  /// file of the same name is kept and the copy becomes `name (2).ext`.
  Future<DocumentFile> import(
    String sourcePath, {
    bool uniqueName = false,
  }) async {
    final dir = await resolveDirectory();
    final name = p.basename(sourcePath);
    final destinationPath = uniqueName
        ? await _freePath(dir, name)
        : p.join(dir.path, name);
    final copied = await File(sourcePath).copy(destinationPath);
    final stat = await copied.stat();
    final extension = p
        .extension(copied.path)
        .replaceFirst('.', '')
        .toLowerCase();

    return DocumentFile(
      path: copied.path,
      name: p.basename(copied.path),
      type: documentTypeFromExtension(extension),
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
    );
  }

  Future<void> delete(String path) => File(path).delete();

  static Future<String> _freePath(Directory dir, String name) async {
    final base = p.basenameWithoutExtension(name);
    final extension = p.extension(name);
    var candidate = p.join(dir.path, name);
    for (var n = 2; await File(candidate).exists(); n++) {
      candidate = p.join(dir.path, '$base ($n)$extension');
    }
    return candidate;
  }
}
