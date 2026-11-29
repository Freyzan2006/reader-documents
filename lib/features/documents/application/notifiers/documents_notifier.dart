import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../providers/documents_providers.dart';

class DocumentsNotifier extends AsyncNotifier<List<DocumentFile>> {
  @override
  Future<List<DocumentFile>> build() =>
      ref.read(documentsRepositoryProvider).list();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(documentsRepositoryProvider).list(),
    );
  }

  Future<DocumentFile> import(
    String sourcePath, {
    bool uniqueName = false,
  }) async {
    final file = await ref
        .read(documentsRepositoryProvider)
        .import(sourcePath, uniqueName: uniqueName);
    await refresh();
    return file;
  }

  Future<void> delete(String path) async {
    await ref.read(documentsRepositoryProvider).delete(path);
    await refresh();
  }

  Future<void> deleteMany(Iterable<String> paths) async {
    final repo = ref.read(documentsRepositoryProvider);
    for (final path in paths) {
      await repo.delete(path);
    }
    await refresh();
  }
}

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<DocumentFile>>(
      DocumentsNotifier.new,
    );
