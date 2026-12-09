import 'package:activity_database/activity_database.dart';

import '../tracking/tracking_switch.dart';
import 'presence_datasource.dart';

final class PresenceRecorder {
  PresenceRecorder(
    this._presenceDatasource,
    this._presenceSpanTable, {
    required this.trackingSwitch,
    this.idleThreshold = const Duration(minutes: 3),
    this.maximumHeartbeatGap = const Duration(seconds: 10),
  });

  final PresenceDatasource _presenceDatasource;
  final PresenceSpanTable _presenceSpanTable;
  final TrackingSwitch trackingSwitch;
  final Duration idleThreshold;
  final Duration maximumHeartbeatGap;
  _OpenPresenceSpan? _openSpan;

  Future<PresenceStateEnum> recordHeartbeat(DateTime now) async {
    if (trackingSwitch.isPaused) {
      _record(PresenceStateEnum.paused, now: now, idleTime: Duration.zero);
      return PresenceStateEnum.paused;
    }

    final idleTime = await _presenceDatasource.getIdleTime();
    final isScreenLocked = await _presenceDatasource.isScreenLocked();
    final isIdle = idleTime >= idleThreshold;
    final state = switch ((isScreenLocked, isIdle)) {
      (true, _) => PresenceStateEnum.locked,
      (false, true) => PresenceStateEnum.idle,
      (false, false) => PresenceStateEnum.active,
    };

    _record(state, now: now, idleTime: idleTime);
    return state;
  }

  void _record(
    PresenceStateEnum state, {
    required DateTime now,
    required Duration idleTime,
  }) {
    final continuingSpan = _continuingSpanAt(now);

    if (continuingSpan != null && continuingSpan.state == state) {
      _presenceSpanTable.updateEndedAt(id: continuingSpan.id, endedAt: now);
      continuingSpan.lastSeenAt = now;
      return;
    }

    var startedAt = continuingSpan?.lastSeenAt ?? now;
    final isActiveTurningIdle =
        continuingSpan?.state == PresenceStateEnum.active &&
        state == PresenceStateEnum.idle;

    if (continuingSpan != null && isActiveTurningIdle) {
      startedAt = _endActiveSpanWhenIdleBegan(
        continuingSpan,
        idleStartedAt: now.subtract(idleTime),
      );
    }

    final id = _presenceSpanTable.insert(
      state: state,
      startedAt: startedAt,
      endedAt: now,
    );
    _openSpan = _OpenPresenceSpan(
      id: id,
      state: state,
      startedAt: startedAt,
      lastSeenAt: now,
    );
  }

  DateTime _endActiveSpanWhenIdleBegan(
    _OpenPresenceSpan activeSpan, {
    required DateTime idleStartedAt,
  }) {
    final activeSpanEndedAt = idleStartedAt.isAfter(activeSpan.startedAt)
        ? idleStartedAt
        : activeSpan.startedAt;
    _presenceSpanTable.updateEndedAt(
      id: activeSpan.id,
      endedAt: activeSpanEndedAt,
    );

    return activeSpanEndedAt;
  }

  _OpenPresenceSpan? _continuingSpanAt(DateTime now) {
    final openSpan = _openSpan;
    if (openSpan == null) return null;

    final isWithinHeartbeatGap =
        now.difference(openSpan.lastSeenAt) <= maximumHeartbeatGap;

    return isWithinHeartbeatGap ? openSpan : null;
  }
}

final class _OpenPresenceSpan {
  _OpenPresenceSpan({
    required this.id,
    required this.state,
    required this.startedAt,
    required this.lastSeenAt,
  });

  final int id;
  final PresenceStateEnum state;
  final DateTime startedAt;
  DateTime lastSeenAt;
}
