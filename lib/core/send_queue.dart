import 'dart:async';

/// Runs transport actions one after another so frames leave in call order.
class SendQueue {
  Future<void> _tail = Future.value();

  /// Schedules [action] after everything queued so far. Failures (for
  /// example an endpoint that just went away) are swallowed so later
  /// actions still run.
  Future<void> add(Future<void> Function() action) {
    final next = _tail.then((_) => action()).catchError((Object _) {});
    _tail = next;
    return next;
  }
}
