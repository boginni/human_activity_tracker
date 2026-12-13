import 'package:activity_database/activity_database.dart';

import '../tracking/tracking_store.dart';

final class InputRecorder {
  InputRecorder(
    this._inputMinuteDatasource, {
    required this.trackingStore,
    this.currentTime = DateTime.now,
  });

  final InputMinuteDatasource _inputMinuteDatasource;
  final TrackingStore trackingStore;
  final DateTime Function() currentTime;
  final Map<DateTime, InputCountsEntity> _pendingCountsByMinute = {};

  void addCounts(InputCountsEntity counts) {
    if (trackingStore.isPaused) return;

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
      _inputMinuteDatasource.addCounts(
        minuteStartedAt: minuteStartedAt,
        counts: counts,
      );
    }

    _pendingCountsByMinute.clear();
  }
}
