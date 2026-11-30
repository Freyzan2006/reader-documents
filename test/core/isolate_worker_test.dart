import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/worker/isolate_worker.dart';

final class _RecordingState implements WorkerState {
  _RecordingState(this._disposed);

  final SendPort _disposed;
  final ran = <int>[];

  @override
  void dispose() => _disposed.send('disposed');
}

// Work sent to the isolate is built in top-level functions so each closure
// captures only its arguments, never the test's ports.

_RecordingState Function() _stateFactory(SendPort disposed) =>
    () => _RecordingState(disposed);

int Function(_RecordingState) _record(int value) => (state) {
  state.ran.add(value);
  return value;
};

/// Keeps the isolate busy when sent with `run`, so every command sent
/// meanwhile is queued before the next task is picked.
int _block(_RecordingState state) {
  final until = DateTime.now().add(const Duration(milliseconds: 150));
  while (DateTime.now().isBefore(until)) {}
  return 0;
}

List<int> _ran(_RecordingState state) => state.ran;

void main() {
  late IsolateWorker<_RecordingState> worker;
  late ReceivePort disposals;

  setUp(() async {
    disposals = ReceivePort();
    worker = await IsolateWorker.spawn(_stateFactory(disposals.sendPort));
  });

  tearDown(() {
    worker.dispose();
    disposals.close();
  });

  test('run returns the value computed on the worker', () async {
    expect(await worker.run(_ran), isEmpty);
  });

  test('run rethrows what the work threw', () {
    expect(
      worker.run<void>(_fail),
      throwsA(
        isA<RemoteError>().having((e) => '$e', 'toString', contains('boom')),
      ),
    );
  });

  test('queued tasks run newest first', () async {
    worker.run(_block);
    final tasks = [for (var i = 1; i <= 3; i++) worker.schedule(_record(i))];

    expect(await Future.wait(tasks.map((t) => t.result)), [1, 2, 3]);
    expect(await worker.run(_ran), [3, 2, 1]);
  });

  test('a cancelled task completes with null and never runs', () async {
    worker.run(_block);
    final kept = worker.schedule(_record(1));
    final dropped = worker.schedule(_record(2));
    dropped.cancel();

    expect(await dropped.result, isNull);
    expect(await kept.result, 1);
    expect(await worker.run(_ran), [1]);
  });

  test('cancelling a group drops only its tasks', () async {
    worker.run(_block);
    final a = worker.schedule(_record(1), group: 'a');
    final b = worker.schedule(_record(2), group: 'b');
    worker.cancelGroup('a');

    expect(await a.result, isNull);
    expect(await b.result, 2);
  });

  test('a task that throws fails its result', () {
    expect(worker.schedule<int>(_fail).result, throwsA(isA<RemoteError>()));
  });

  test('map converts the value and still cancels the source', () async {
    final mapped = worker.schedule(_record(2)).map((v) => '$v!');
    expect(await mapped.result, '2!');

    worker.run(_block);
    final dropped = worker.schedule(_record(3)).map((v) => '$v');
    dropped.cancel();
    expect(await dropped.result, isNull);
  });

  test('dispose settles pending work and disposes the state', () async {
    final busy = worker.run(_block);
    final task = worker.schedule(_record(1));
    final call = worker.run(_ran);
    final settled = Future.wait([
      expectLater(busy, throwsA(isA<WorkerDisposedException>())),
      expectLater(call, throwsA(isA<WorkerDisposedException>())),
      expectLater(task.result, completion(isNull)),
    ]);
    worker.dispose();

    await settled;
    expect(await disposals.first, 'disposed');
    await expectLater(
      worker.run(_ran),
      throwsA(isA<WorkerDisposedException>()),
    );
    expect(await worker.schedule(_record(4)).result, isNull);
  });
}

Never _fail(_RecordingState state) => throw StateError('boom');
