import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/data/network/dio/dio_network_client.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';

typedef _Handler = Future<ResponseBody> Function(
  RequestOptions options,
  Future<void>? cancel,
);

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final _Handler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

DioNetworkClient _client(_Adapter adapter) => DioNetworkClient(
  dio: Dio(
    BaseOptions(headers: const {'User-Agent': DioNetworkClient.userAgent}),
  )..httpClientAdapter = adapter,
);

void main() {
  late Directory temp;

  setUp(() async => temp = await Directory.systemTemp.createTemp('dio'));
  tearDown(() => temp.delete(recursive: true));

  test('decodes JSON and sends only a generic User-Agent', () async {
    final adapter = _Adapter(
      (_, _) async => ResponseBody.fromString(
        '{"ok": true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    final json = await _client(adapter).getJson(Uri.parse('https://x.test/a'));

    expect(json, {'ok': true});
    final headers = adapter.requests.single.headers;
    expect(headers['User-Agent'], DioNetworkClient.userAgent);
    expect(
      headers.keys.map((key) => key.toLowerCase()),
      isNot(contains('cookie')),
    );
  });

  test('maps an HTTP error to NetworkException with its status', () {
    final adapter = _Adapter((_, _) async => ResponseBody.fromString('', 503));

    expect(
      _client(adapter).getText(Uri.parse('https://x.test/a')),
      throwsA(
        isA<NetworkException>().having(
          (error) => error.statusCode,
          'statusCode',
          503,
        ),
      ),
    );
  });

  test('downloads to a file and reports progress', () async {
    final adapter = _Adapter(
      (_, _) async => ResponseBody.fromBytes(
        '%PDF-1.7'.codeUnits,
        200,
        headers: {
          Headers.contentLengthHeader: ['8'],
        },
      ),
    );
    final destination = File('${temp.path}/book.pdf');
    final progress = <double?>[];

    await _client(adapter).download(
      Uri.parse('https://x.test/book.pdf'),
      destination,
      onProgress: progress.add,
    );

    expect(await destination.readAsString(), '%PDF-1.7');
    expect(progress.first, isNull);
    expect(progress.last, 1.0);
  });

  test('cancelling removes the partial file', () async {
    final body = StreamController<Uint8List>();
    final adapter = _Adapter((_, cancel) async {
      unawaited(cancel?.then((_) => body.close()));
      return ResponseBody(body.stream, 200);
    });
    final destination = File('${temp.path}/book.pdf');
    final cancel = Completer<void>();

    final download = _client(adapter).download(
      Uri.parse('https://x.test/book.pdf'),
      destination,
      cancel: cancel.future,
    );
    body.add(Uint8List.fromList('%PDF'.codeUnits));
    await Future<void>.delayed(Duration.zero);
    cancel.complete();

    await expectLater(download, throwsA(isA<NetworkCancelledException>()));
    expect(await destination.exists(), isFalse);
  });
}
