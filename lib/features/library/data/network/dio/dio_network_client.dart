import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../network_client.dart';

/// [NetworkClient] on top of `dio`. The only file that imports
/// `package:dio` (enforced by `library_boundaries_test.dart`); no dio type
/// leaks out of it, so the transport can be swapped without touching APIs.
///
/// No cookies, accounts or identifying headers are sent — only a generic
/// User-Agent, as public APIs such as the Internet Archive ask clients to.
class DioNetworkClient implements NetworkClient {
  DioNetworkClient({Dio? dio, Duration timeout = const Duration(seconds: 20)})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: timeout,
              receiveTimeout: timeout,
              headers: const {'User-Agent': userAgent},
            ),
          );

  static const userAgent = 'MDocumentsManager (Flutter; book library)';

  /// Large scans can take minutes; only the gap between bytes counts.
  static const _downloadIdleTimeout = Duration(seconds: 60);

  final Dio _dio;

  @override
  Future<Object?> getJson(Uri url) => _guard(url, () async {
    final response = await _dio.getUri<Object?>(
      url,
      options: Options(responseType: ResponseType.json),
    );
    return response.data;
  });

  @override
  Future<String> getText(Uri url) => _guard(url, () async {
    final response = await _dio.getUri<String>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  });

  @override
  Future<void> download(
    Uri url,
    File destination, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  }) async {
    final cancelToken = CancelToken();
    unawaited(cancel?.then((_) => cancelToken.cancel()));
    onProgress?.call(null);

    try {
      await _guard(
        url,
        () => _dio.downloadUri(
          url,
          destination.path,
          cancelToken: cancelToken,
          options: Options(receiveTimeout: _downloadIdleTimeout),
          onReceiveProgress: (received, total) => onProgress?.call(
            total <= 0 ? null : (received / total).clamp(0.0, 1.0),
          ),
        ),
      );
    } catch (_) {
      if (await destination.exists()) await destination.delete();
      rethrow;
    }
  }

  @override
  void close() => _dio.close(force: true);

  static Future<T> _guard<T>(Uri url, Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw switch (error.type) {
        DioExceptionType.cancel => const NetworkCancelledException(),
        DioExceptionType.badResponse => NetworkException(
          'Request to ${url.host} failed',
          statusCode: error.response?.statusCode,
        ),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => NetworkException(
          'Timed out: ${url.host}',
        ),
        _ => NetworkException('Could not reach ${url.host}'),
      };
    }
  }
}
