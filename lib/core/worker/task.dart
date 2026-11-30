/// Work queued on an [IsolateWorker] that can be dropped before it runs.
///
/// [result] completes with the value, with the error the work threw, or with
/// null when the task was cancelled (by [cancel], a group cancellation, or
/// the worker shutting down) before it ran.
final class Task<T extends Object> {
  Task(this.result, this._cancel);

  final Future<T?> result;
  final void Function() _cancel;

  /// Drops the task if it has not started. A task already running finishes
  /// and its result is delivered as usual.
  void cancel() => _cancel();

  /// A task that converts this one's value on the calling isolate (for
  /// example, materialising transferred bytes) and cancels this one.
  Task<U> map<U extends Object>(U Function(T value) convert) => Task(
    result.then((value) => value == null ? null : convert(value)),
    _cancel,
  );
}
