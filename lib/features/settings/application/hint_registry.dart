import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/application/providers/recent_shortcuts_hint.dart';

/// Every dismissible hint in the app. Register a new hint here so that
/// "Reset hints" clears it too.
final hintResets = <Future<void> Function(WidgetRef)>[
  (ref) => ref.read(gestureHintSeenProvider.notifier).reset(),
  (ref) => ref.read(continueReadingTileHintSeenProvider.notifier).reset(),
  (ref) => ref.read(recentShortcutsHintSeenProvider.notifier).reset(),
];
