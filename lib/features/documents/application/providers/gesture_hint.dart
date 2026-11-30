import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/storage/json_global_store.dart';
import 'package:reader_documents/core/storage/seen_flag.dart';

class GestureHintRepository extends JsonGlobalStore<bool> with SeenFlagStore {
  const GestureHintRepository();

  @override
  String get key => 'document_gesture_hint_seen';
}

final gestureHintRepositoryProvider = Provider<GestureHintRepository>(
  (ref) => const GestureHintRepository(),
);

class GestureHintNotifier extends SeenFlagNotifier<GestureHintRepository> {
  @override
  Provider<GestureHintRepository> get repositoryProvider =>
      gestureHintRepositoryProvider;
}

final gestureHintSeenProvider =
    AsyncNotifierProvider<GestureHintNotifier, bool>(GestureHintNotifier.new);
