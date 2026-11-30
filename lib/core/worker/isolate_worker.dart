import 'dart:async';
import 'dart:collection';
import 'dart:isolate';

import 'task.dart';

export 'task.dart';

/// State owned by an [IsolateWorker]'s isolate, such as native handles that
/// must only be used from one thread. Created on the worker isolate.
abstract interface class WorkerState {
  void dispose();
}

final class WorkerDisposedException implements Exception {
  const WorkerDisposedException();

  @override
  String toString() => 'WorkerDisposedException: the worker has shut down';
}

/// A long-lived background isolate that owns a [WorkerState] and runs work
/// against it, so slow or blocking calls (native decoders, FFI) never stall
/// the UI isolate.
///
/// Two kinds of work:
/// - [run]: executed in arrival order, ahead of queued tasks. For quick,
///   ordering-sensitive calls such as opening or closing a resource.
/// - [schedule]: queued and executed newest-first, one per event-loop turn,
///   so cancellations and fresher requests are seen between tasks. For
///   expensive work whose relevance decays, such as rendering what is on
///   screen.
///
/// Work is sent to the isolate as a closure, so it must only capture
/// sendable values (numbers, strings, records of them), never `this` of a
/// main-isolate object.
final class IsolateWorker<S extends WorkerState> {
  IsolateWorker._(this._commands, this._responses, this._exit) {
    _responses.listen(_onResponse);
    _exit.listen((_) => _onExit());
  }

  static Future<IsolateWorker<S>> spawn<S extends WorkerState>(
    S Function() createState, {
    String debugName = 'worker',
  }) async {
    final responses = ReceivePort('$debugName-responses');
    final exit = ReceivePort('$debugName-exit');
    final setup = ReceivePort('$debugName-setup');
    await Isolate.spawn(
      _workerMain,
      (setup.sendPort, responses.sendPort, createState),
      debugName: debugName,
      errorsAreFatal: false,
      onExit: exit.sendPort,
    );
    final commands = await setup.first as SendPort;
    setup.close();
    return IsolateWorker._(commands, responses, exit);
  }

  final SendPort _commands;
  final ReceivePort _responses;
  final ReceivePort _exit;
  final Map<int, Completer<Object?>> _pending = {};
  final Set<int> _scheduled = {};
  var _nextId = 0;
  var _disposed = false;

  bool get isDisposed => _disposed;

  /// Runs [action] on the worker as soon as it is received, ahead of any
  /// queued task. Completes with its value or rethrows its error (as a
  /// [RemoteError]); throws [WorkerDisposedException] after [dispose].
  Future<T> run<T>(T Function(S state) action) async {
    final value = await _send(
      (id) => _Run(id, _erase(action)),
      scheduled: false,
    );
    return value as T;
  }

  /// Queues [action]; see [Task] for how it completes. Tasks sharing a
  /// [group] can be dropped together with [cancelGroup].
  Task<T> schedule<T extends Object>(
    T Function(S state) action, {
    Object? group,
  }) {
    final id = _nextId++;
    final result = _send(
      (_) => _Schedule(id, _erase(action), group),
      id: id,
      scheduled: true,
    );
    return Task(result.then((value) => value as T?), () => _cancel(id));
  }

  void cancelGroup(Object group) {
    if (!_disposed) _commands.send(_CancelGroup(group));
  }

  /// Settles all pending work (tasks with null, [run] calls with
  /// [WorkerDisposedException]), then shuts the isolate down after its
  /// state is disposed. Safe to call more than once.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _commands.send(const _Shutdown());
    _settleAll();
  }

  /// Wraps [action] for the untyped worker loop. Static on purpose: a
  /// closure that names the class's `S` would capture `this`, which holds
  /// ports and cannot be sent to the isolate.
  static _Action _erase<S, T>(T Function(S state) action) =>
      (state) => action(state as S);

  void _cancel(int id) {
    if (!_disposed && _pending.containsKey(id)) _commands.send(_Cancel(id));
  }

  Future<Object?> _send(
    _Command Function(int id) build, {
    required bool scheduled,
    int? id,
  }) {
    if (_disposed) {
      return scheduled
          ? Future.value()
          : Future.error(const WorkerDisposedException());
    }
    final requestId = id ?? _nextId++;
    final completer = Completer<Object?>();
    _pending[requestId] = completer;
    if (scheduled) _scheduled.add(requestId);
    _commands.send(build(requestId));
    return completer.future;
  }

  void _onResponse(Object? message) {
    final (id, outcome) = message! as (int, _Outcome);
    _scheduled.remove(id);
    final completer = _pending.remove(id);
    if (completer == null) return;
    switch (outcome) {
      case _Done(:final value):
        completer.complete(value);
      case _Failed(:final error, :final stack):
        completer.completeError(RemoteError(error, stack));
      case _Dropped():
        completer.complete(null);
    }
  }

  void _onExit() {
    _disposed = true;
    _settleAll();
    _responses.close();
    _exit.close();
  }

  void _settleAll() {
    for (final MapEntry(key: id, value: completer) in _pending.entries) {
      if (_scheduled.contains(id)) {
        completer.complete(null);
      } else {
        completer.completeError(const WorkerDisposedException());
      }
    }
    _pending.clear();
    _scheduled.clear();
  }
}

typedef _Action = Object? Function(Object state);

sealed class _Command {
  const _Command();
}

final class _Run extends _Command {
  const _Run(this.id, this.action);
  final int id;
  final _Action action;
}

final class _Schedule extends _Command {
  const _Schedule(this.id, this.action, this.group);
  final int id;
  final _Action action;
  final Object? group;
}

final class _Cancel extends _Command {
  const _Cancel(this.id);
  final int id;
}

final class _CancelGroup extends _Command {
  const _CancelGroup(this.group);
  final Object group;
}

final class _Shutdown extends _Command {
  const _Shutdown();
}

sealed class _Outcome {
  const _Outcome();
}

final class _Done extends _Outcome {
  const _Done(this.value);
  final Object? value;
}

final class _Failed extends _Outcome {
  const _Failed(this.error, this.stack);
  final String error;
  final String stack;
}

final class _Dropped extends _Outcome {
  const _Dropped();
}

void _workerMain((SendPort, SendPort, WorkerState Function()) args) {
  final (setup, responses, createState) = args;
  final commands = ReceivePort();
  final loop = _WorkerLoop(createState(), responses, commands);
  commands.listen((message) => loop.handle(message! as _Command));
  setup.send(commands.sendPort);
}

final class _WorkerLoop {
  _WorkerLoop(this._state, this._responses, this._commands);

  final WorkerState _state;
  final SendPort _responses;
  final ReceivePort _commands;
  final LinkedHashMap<int, _Schedule> _queue = LinkedHashMap();
  var _draining = false;

  void handle(_Command command) {
    switch (command) {
      case _Run(:final id, :final action):
        _responses.send((id, _execute(action)));
      case _Schedule():
        _queue[command.id] = command;
        unawaited(_drain());
      case _Cancel(:final id):
        if (_queue.remove(id) != null) _responses.send((id, const _Dropped()));
      case _CancelGroup(:final group):
        final dropped = [
          for (final task in _queue.values)
            if (task.group == group) task.id,
        ];
        for (final id in dropped) {
          _queue.remove(id);
          _responses.send((id, const _Dropped()));
        }
      case _Shutdown():
        _queue.clear();
        _commands.close();
        try {
          _state.dispose();
        } finally {
          Isolate.exit();
        }
    }
  }

  _Outcome _execute(_Action action) {
    try {
      return _Done(action(_state));
    } catch (error, stack) {
      return _Failed('$error', '$stack');
    }
  }

  /// Runs one queued task per event-loop turn, newest first, so commands
  /// that arrived meanwhile (cancellations, fresher tasks) are handled
  /// before the next one starts.
  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_queue.isNotEmpty) {
        await Future<void>.delayed(Duration.zero);
        if (_queue.isEmpty) break;
        final task = _queue.remove(_queue.keys.last)!;
        _responses.send((task.id, _execute(task.action)));
      }
    } finally {
      _draining = false;
    }
  }
}
