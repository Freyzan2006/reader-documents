import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/documents/data/models/document_removal.dart';

import '../providers/documents_providers.dart';
import 'document_titles_notifier.dart';
import 'favorites_notifier.dart';
import 'recently_opened_notifier.dart';
import 'tags_notifier.dart';

class DocumentsNotifier extends AsyncNotifier<List<DocumentFile>> {
  int _refreshRevision = 0;

  @override
  Future<List<DocumentFile>> build() =>
      ref.read(documentsRepositoryProvider).list();

  Future<void> refresh() async {
    final revision = ++_refreshRevision;
    final result = await AsyncValue.guard(
      () => ref.read(documentsRepositoryProvider).list(),
    );
    if (ref.mounted && revision == _refreshRevision) state = result;
  }

  Future<DocumentFile> import(
    String sourcePath, {
    required DocumentOrigin origin,
    bool consumeSource = false,
  }) async {
    final origins = ref.read(documentOriginsRepositoryProvider);
    final device = ref.read(deviceDocumentsProvider);
    final DocumentFile file;
    try {
      file = await ref
          .read(documentsRepositoryProvider)
          .import(sourcePath, consumeSource: consumeSource);
    } catch (_) {
      final uri = origin.originalUri;
      if (uri != null) await device.forgetOriginal(uri);
      rethrow;
    }
    final change = await origins.record(file.path, origin);
    for (final uri in change.releasedUris) {
      await device.forgetOriginal(uri);
    }
    await refresh();
    return file;
  }

  Future<DocumentRemovalResult> remove(DocumentRemoval removal) async {
    final repo = ref.read(documentsRepositoryProvider);
    final origins = ref.read(documentOriginsRepositoryProvider);
    final device = ref.read(deviceDocumentsProvider);
    final stores = ref.read(documentDataStoresProvider);
    var keptOriginals = 0;
    for (final path in removal.paths) {
      final originalUri = (await origins.originOf(path)).originalUri;
      if (originalUri != null) {
        if (!removal.deleteOriginals) {
          await device.forgetOriginal(originalUri);
        } else if (!await device.deleteOriginal(originalUri)) {
          keptOriginals++;
        }
      }
      await repo.delete(path);
      for (final store in stores) {
        await store.clear(path);
      }
      ref
        ..invalidate(lastReadingProgressPageProvider(path))
        ..invalidate(lastReadingOffsetProvider(path))
        ..invalidate(pageCountProvider(path));
    }
    ref
      ..invalidate(favoritesProvider)
      ..invalidate(tagsProvider)
      ..invalidate(recentlyOpenedProvider)
      ..invalidate(documentTitlesProvider);
    await refresh();
    return DocumentRemovalResult(keptOriginals: keptOriginals);
  }
}

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<DocumentFile>>(
      DocumentsNotifier.new,
    );
