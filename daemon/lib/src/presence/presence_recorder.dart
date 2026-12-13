import 'package:activity_database/activity_database.dart';

import '../tracking/tracking_store.dart';
import 'open_presence_span_entity.dart';
import 'presence_datasource.dart';

final class PresenceRecorder {
  PresenceRecorder(
    this._presenceDatasource,
    this._presenceSpanDatasource, {
    required this.trackingStore,
    this.idleThreshold = const Duration(minutes: 3),
    this.maximumHeartbeatGap = const Duration(seconds: 10),
  });

  final PresenceDatasource _presenceDatasource;
  final PresenceSpanDatasource _presenceSpanDatasource;
  final TrackingStore trackingStore;
  final Duration idleThreshold;
  final Duration maximumHeartbeatGap;
  OpenPresenceSpanEntity? _openSpan;

  Future<PresenceStateEnum> recordHeartbeat(DateTime now) async {
    if (trackingStore.isPaused) {
      _recordState(PresenceStateEnum.paused, now: now, idleTime: Duration.zero);
      return PresenceStateEnum.paused;
    }

    final idleTime = await _presenceDatasource.getIdleTime();
    final isScreenLocked = await _presenceDatasource.isScreenLocked();
    final isIdle = idleTime >= idleThreshold;
    final unlockedState = isIdle
        ? PresenceStateEnum.idle
        : PresenceStateEnum.active;
    final state = isScreenLocked ? PresenceStateEnum.locked : unlockedState;

    _recordState(state, now: now, idleTime: idleTime);

    return state;
  }

  void _recordState(
    PresenceStateEnum state, {
    required DateTime now,
    required Duration idleTime,
  }) {
    final continuingSpan = _continuingSpanAt(now);

    if (continuingSpan != null && continuingSpan.state == state) {
      _presenceSpanDatasource.updateEndedAt(
        id: continuingSpan.id,
        endedAt: now,
      );
      _openSpan = continuingSpan.seenAt(now);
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

    final id = _presenceSpanDatasource.insert(
      state: state,
      startedAt: startedAt,
      endedAt: now,
    );

    _openSpan = OpenPresenceSpanEntity(
      id: id,
      state: state,
      startedAt: startedAt,
      lastSeenAt: now,
    );
  }

  DateTime _endActiveSpanWhenIdleBegan(
    OpenPresenceSpanEntity activeSpan, {
    required DateTime idleStartedAt,
  }) {
    final activeSpanEndedAt = idleStartedAt.isAfter(activeSpan.startedAt)
        ? idleStartedAt
        : activeSpan.startedAt;

    _presenceSpanDatasource.updateEndedAt(
      id: activeSpan.id,
      endedAt: activeSpanEndedAt,
    );

    return activeSpanEndedAt;
  }

  OpenPresenceSpanEntity? _continuingSpanAt(DateTime now) {
    final openSpan = _openSpan;

    if (openSpan == null) return null;

    final isWithinHeartbeatGap =
        now.difference(openSpan.lastSeenAt) <= maximumHeartbeatGap;

    return isWithinHeartbeatGap ? openSpan : null;
  }
}
