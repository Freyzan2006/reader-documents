import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/storage/json_global_store.dart';
import 'package:reader_documents/core/storage/seen_flag.dart';

class RecentShortcutsHintRepository extends JsonGlobalStore<bool>
    with SeenFlagStore {
  const RecentShortcutsHintRepository();

  @override
  String get key => 'recent_shortcuts_hint_seen';
}

final recentShortcutsHintRepositoryProvider =
    Provider<RecentShortcutsHintRepository>(
      (ref) => const RecentShortcutsHintRepository(),
    );

class RecentShortcutsHintNotifier
    extends SeenFlagNotifier<RecentShortcutsHintRepository> {
  @override
  Provider<RecentShortcutsHintRepository> get repositoryProvider =>
      recentShortcutsHintRepositoryProvider;
}

final recentShortcutsHintSeenProvider =
    AsyncNotifierProvider<RecentShortcutsHintNotifier, bool>(
      RecentShortcutsHintNotifier.new,
    );
