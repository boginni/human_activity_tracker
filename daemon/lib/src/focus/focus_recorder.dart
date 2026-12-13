import 'package:activity_database/activity_database.dart';

import 'focused_window_datasource.dart';
import 'open_focus_span_entity.dart';

final class FocusRecorder {
  FocusRecorder(
    this._focusedWindowDatasource,
    this._focusSpanDatasource, {
    this.maximumHeartbeatGap = const Duration(seconds: 10),
  });

  final FocusedWindowDatasource _focusedWindowDatasource;
  final FocusSpanDatasource _focusSpanDatasource;
  final Duration maximumHeartbeatGap;
  OpenFocusSpanEntity? _openSpan;

  Future<void> recordHeartbeat(DateTime now) async {
    final focusedWindow = await _focusedWindowDatasource.getFocusedWindow();

    if (focusedWindow == null) {
      closeOpenSpan();
      return;
    }

    final continuingSpan = _continuingSpanAt(now);

    if (continuingSpan != null && continuingSpan.window == focusedWindow) {
      _focusSpanDatasource.updateEndedAt(id: continuingSpan.id, endedAt: now);
      _openSpan = continuingSpan.seenAt(now);
      return;
    }

    final startedAt = continuingSpan?.lastSeenAt ?? now;
    final id = _focusSpanDatasource.insert(
      appId: focusedWindow.appId,
      appName: focusedWindow.appName,
      windowTitle: focusedWindow.windowTitle,
      startedAt: startedAt,
      endedAt: now,
    );

    _openSpan = OpenFocusSpanEntity(
      id: id,
      window: focusedWindow,
      lastSeenAt: now,
    );
  }

  void closeOpenSpan() => _openSpan = null;

  OpenFocusSpanEntity? _continuingSpanAt(DateTime now) {
    final openSpan = _openSpan;

    if (openSpan == null) return null;

    final isWithinHeartbeatGap =
        now.difference(openSpan.lastSeenAt) <= maximumHeartbeatGap;

    return isWithinHeartbeatGap ? openSpan : null;
  }
}
