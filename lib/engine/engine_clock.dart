import 'dart:async';

/// Cancellable handle returned by [EngineClock.schedule].
abstract class EngineTimer {
  bool get isActive;
  void cancel();
}

/// Injectable clock for typing delays, timed replies, and silence pauses.
/// Lets tests advance time instantly with [FakeEngineClock].
abstract class EngineClock {
  DateTime now();
  EngineTimer schedule(Duration delay, void Function() callback);
}

class _RealEngineTimer implements EngineTimer {
  _RealEngineTimer(this._timer);
  final Timer _timer;

  @override
  bool get isActive => _timer.isActive;

  @override
  void cancel() => _timer.cancel();
}

class RealEngineClock implements EngineClock {
  const RealEngineClock();

  @override
  DateTime now() => DateTime.now();

  @override
  EngineTimer schedule(Duration delay, void Function() callback) {
    return _RealEngineTimer(Timer(delay, callback));
  }
}

class _FakeScheduledTask implements EngineTimer {
  _FakeScheduledTask({
    required this.fireAt,
    required this.sequence,
    required this.callback,
  });

  final Duration fireAt;
  final int sequence;
  final void Function() callback;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  void cancel() {
    _active = false;
  }

  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }
}

/// Deterministic virtual clock for unit tests. Never waits in real time.
class FakeEngineClock implements EngineClock {
  FakeEngineClock({DateTime? startTime})
      : _startTime = startTime ?? DateTime.utc(2026, 11, 12, 2, 14);

  final DateTime _startTime;
  Duration _elapsed = Duration.zero;
  int _sequence = 0;
  final List<_FakeScheduledTask> _tasks = [];

  Duration get elapsed => _elapsed;
  int get pendingCount => _tasks.where((t) => t.isActive).length;

  @override
  DateTime now() => _startTime.add(_elapsed);

  @override
  EngineTimer schedule(Duration delay, void Function() callback) {
    final safeDelay = delay.isNegative ? Duration.zero : delay;
    final task = _FakeScheduledTask(
      fireAt: _elapsed + safeDelay,
      sequence: _sequence++,
      callback: callback,
    );
    _tasks.add(task);
    return task;
  }

  /// Advances virtual time by [duration], firing due timers in order.
  void elapse(Duration duration) {
    final target = _elapsed + duration;
    while (true) {
      _FakeScheduledTask? next;
      for (final task in _tasks) {
        if (!task.isActive || task.fireAt > target) continue;
        if (next == null ||
            task.fireAt < next.fireAt ||
            (task.fireAt == next.fireAt && task.sequence < next.sequence)) {
          next = task;
        }
      }
      if (next == null) break;
      _elapsed = next.fireAt;
      next.fire();
      _tasks.removeWhere((t) => !t.isActive);
    }
    _elapsed = target;
  }
}
