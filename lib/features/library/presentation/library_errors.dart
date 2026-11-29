import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/network/network_client.dart';
import '../data/repositories/library_repository.dart';

/// A short, user-facing explanation of a library error.
String libraryErrorMessage(AppLocalizations l10n, Object error) =>
    switch (error) {
      LibraryInvalidFileException() => l10n.libraryInvalidFile,
      NetworkException() => l10n.libraryOffline,
      LibrarySearchException(:final errors)
          when errors.values.every((error) => error is NetworkException) =>
        l10n.libraryOffline,
      _ => '$error',
    };
