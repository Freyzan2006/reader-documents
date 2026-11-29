import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/storage/json_global_store.dart';
import 'package:reader_documents/core/storage/seen_flag.dart';

class ContinueReadingTileHintRepository extends JsonGlobalStore<bool> {
  const ContinueReadingTileHintRepository();

  @override
  String get key => 'continue_reading_tile_hint_seen';

  @override
  Object? encode(bool value) => value;

  @override
  bool decode(Object? json) => json as bool;
}

final continueReadingTileHintRepositoryProvider =
    Provider<ContinueReadingTileHintRepository>(
      (ref) => const ContinueReadingTileHintRepository(),
    );

class ContinueReadingTileHintNotifier
    extends SeenFlagNotifier<ContinueReadingTileHintRepository> {
  @override
  Provider<ContinueReadingTileHintRepository> get repositoryProvider =>
      continueReadingTileHintRepositoryProvider;
}

final continueReadingTileHintSeenProvider =
    AsyncNotifierProvider<ContinueReadingTileHintNotifier, bool>(
      ContinueReadingTileHintNotifier.new,
    );
