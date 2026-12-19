import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';

import 'cache_commands.dart';
import 'storage_usage.dart';

final storageUsageProvider = FutureProvider.autoDispose<StorageUsage>((
  ref,
) async {
  final documents = await ref.watch(documentsProvider.future);
  final cacheBytes = await ref.watch(cacheSizeProvider.future);
  return StorageUsage.from(documents, cacheBytes: cacheBytes);
});
