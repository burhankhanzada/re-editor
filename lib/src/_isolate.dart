part of re_editor;

typedef IsolateRunnable<Req, Res> = Res Function(Req req);
typedef IsolateCallback<Res> = void Function(Res res);

/// Runs [_runnable] on the main thread.
///
/// Forked from re_editor 0.9.0 to drop the `isolate_manager` dependency, which
/// transitively pulls `isolate_contactor` -> `dart:html` and blocks WebAssembly
/// compilation. Syntax highlighting now runs via a microtask (preserving the
/// original asynchronous delivery) instead of a background isolate; for the
/// editor's typical file sizes the cost is negligible, and background isolates
/// weren't usable on the web anyway.
class _IsolateTasker<Req, Res> {
  final String name;
  final IsolateRunnable<Req, Res> _runnable;
  var _closed = false;

  _IsolateTasker(this.name, IsolateRunnable<Req, Res> runnable)
      : _runnable = runnable;

  void run(Req req, IsolateCallback<Res> callback) {
    if (_closed) {
      return;
    }
    scheduleMicrotask(() {
      if (_closed) {
        return;
      }
      final Res res;
      try {
        res = _runnable(req);
      } catch (_) {
        return;
      }
      if (_closed) {
        return;
      }
      callback(res);
    });
  }

  void close() {
    _closed = true;
  }
}
