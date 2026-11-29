import 'dart:io';

/// Thrown when a request fails: no connection, timeout or a non-2xx status.
class NetworkException implements Exception {
  const NetworkException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null ? message : '$message ($statusCode)';
}

/// Thrown when a download is stopped through its `cancel` trigger.
class NetworkCancelledException implements Exception {
  const NetworkCancelledException();
}

/// Transport used by every [LibraryApi]. APIs depend on this interface only;
/// the concrete client (dio today) is chosen in `library_providers.dart`
/// and is the only place that knows the HTTP library.
abstract interface class NetworkClient {
  /// GETs [url] and decodes the body as JSON.
  Future<Object?> getJson(Uri url);

  /// GETs [url] and returns the body as text.
  Future<String> getText(Uri url);

  /// Streams [url] into [destination]. [onProgress] gets a 0..1 fraction
  /// when the size is known, `null` otherwise. Completing [cancel] stops the
  /// transfer, deletes the partial file and throws
  /// [NetworkCancelledException].
  Future<void> download(
    Uri url,
    File destination, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  });

  void close();
}
