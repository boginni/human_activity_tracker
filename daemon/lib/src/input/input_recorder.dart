import 'package:activity_database/activity_database.dart';

import '../tracking/tracking_switch.dart';

final class InputRecorder {
  InputRecorder(
    this._inputMinuteTable, {
    required this.trackingSwitch,
    this.currentTime = DateTime.now,
  });

  final InputMinuteTable _inputMinuteTable;
  final TrackingSwitch trackingSwitch;
  final DateTime Function() currentTime;
  final Map<DateTime, InputCounts> _pendingCountsByMinute = {};

  void addCounts(InputCounts counts) {
    if (trackingSwitch.isPaused) return;

    final now = currentTime();
    final minuteStartedAt = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    _pendingCountsByMinute.update(
      minuteStartedAt,
      (pendingCounts) => pendingCounts + counts,
      ifAbsent: () => counts,
    );
  }

  void flush() {
    for (final MapEntry(key: minuteStartedAt, value: counts)
        in _pendingCountsByMinute.entries) {
      _inputMinuteTable.addCounts(
        minuteStartedAt: minuteStartedAt,
        counts: counts,
      );
    }
    _pendingCountsByMinute.clear();
  }
}
