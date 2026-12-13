import 'package:activity_database/activity_database.dart';

import 'focus/focus_recorder.dart';
import 'input/input_recorder.dart';
import 'logging/repeated_failure_log.dart';
import 'presence/presence_recorder.dart';

final class ActivityDaemon {
  ActivityDaemon(
    this._presenceRecorder,
    this._focusRecorder,
    this._inputRecorder, {
    required this.presenceFailureLog,
    required this.focusFailureLog,
    required this.inputFailureLog,
    this.heartbeatInterval = const Duration(seconds: 2),
    this.currentTime = DateTime.now,
  });

  final PresenceRecorder _presenceRecorder;
  final FocusRecorder _focusRecorder;
  final InputRecorder _inputRecorder;
  final RepeatedFailureLog presenceFailureLog;
  final RepeatedFailureLog focusFailureLog;
  final RepeatedFailureLog inputFailureLog;
  final Duration heartbeatInterval;
  final DateTime Function() currentTime;
  bool _isRunning = false;

  Future<void> run() async {
    _isRunning = true;

    while (_isRunning) {
      await recordHeartbeat();
      await Future<void>.delayed(heartbeatInterval);
    }

    _flushInput();
  }

  void stop() => _isRunning = false;

  Future<void> recordHeartbeat() async {
    final now = currentTime();
    final presenceState = await _recordPresence(now);
    final isUserAwayOrPaused =
        presenceState == PresenceStateEnum.locked ||
        presenceState == PresenceStateEnum.paused;

    if (isUserAwayOrPaused) {
      _focusRecorder.closeOpenSpan();
    } else {
      await _recordFocus(now);
    }

    _flushInput();
  }

  Future<PresenceStateEnum?> _recordPresence(DateTime now) async {
    try {
      final presenceState = await _presenceRecorder.recordHeartbeat(now);

      presenceFailureLog.reportSuccess();
      return presenceState;
    } catch (error) {
      presenceFailureLog.reportFailure(error);
      return null;
    }
  }

  Future<void> _recordFocus(DateTime now) async {
    try {
      await _focusRecorder.recordHeartbeat(now);
      focusFailureLog.reportSuccess();
    } catch (error) {
      _focusRecorder.closeOpenSpan();
      focusFailureLog.reportFailure(error);
    }
  }

  void _flushInput() {
    try {
      _inputRecorder.flush();
      inputFailureLog.reportSuccess();
    } catch (error) {
      inputFailureLog.reportFailure(error);
    }
  }
}
