import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app/application.dart';
import 'core/config/app_brand.dart';
import 'core/ui_kit/ui_kit.dart';
import 'features/documents/application/continue_reading_tile.dart';
import 'features/documents/application/document_shortcuts.dart';
import 'features/documents/data/repositories/document_data_stores.dart';

void main() async {
  AppIcons.prepareTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  DocumentShortcuts.initialize();
  ContinueReadingTile.initialize();
  await AppBrand.load();
  // A failure here leaves keys as absolute paths for this run; startup
  // still goes on and the splash reports any storage error.
  await prepareDocumentKeys().catchError((Object _) {});
  runApp(const ProviderScope(child: Application()));
}
