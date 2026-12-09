import 'package:activity_database/activity_database.dart';

import 'focused_window.dart';
import 'focused_window_datasource.dart';

final class FocusRecorder {
  FocusRecorder(
    this._focusedWindowDatasource,
    this._focusSpanTable, {
    this.maximumHeartbeatGap = const Duration(seconds: 10),
  });

  final FocusedWindowDatasource _focusedWindowDatasource;
  final FocusSpanTable _focusSpanTable;
  final Duration maximumHeartbeatGap;
  _OpenFocusSpan? _openSpan;

  Future<void> recordHeartbeat(DateTime now) async {
    final focusedWindow = await _focusedWindowDatasource.getFocusedWindow();

    if (focusedWindow == null) {
      closeOpenSpan();
      return;
    }

    final continuingSpan = _continuingSpanAt(now);

    if (continuingSpan != null && continuingSpan.window == focusedWindow) {
      _focusSpanTable.updateEndedAt(id: continuingSpan.id, endedAt: now);
      continuingSpan.lastSeenAt = now;
      return;
    }

    final startedAt = continuingSpan?.lastSeenAt ?? now;
    final id = _focusSpanTable.insert(
      appId: focusedWindow.appId,
      appName: focusedWindow.appName,
      windowTitle: focusedWindow.windowTitle,
      startedAt: startedAt,
      endedAt: now,
    );
    _openSpan = _OpenFocusSpan(id: id, window: focusedWindow, lastSeenAt: now);
  }

  void closeOpenSpan() => _openSpan = null;

  _OpenFocusSpan? _continuingSpanAt(DateTime now) {
    final openSpan = _openSpan;
    if (openSpan == null) return null;

    final isWithinHeartbeatGap =
        now.difference(openSpan.lastSeenAt) <= maximumHeartbeatGap;

    return isWithinHeartbeatGap ? openSpan : null;
  }
}

final class _OpenFocusSpan {
  _OpenFocusSpan({
    required this.id,
    required this.window,
    required this.lastSeenAt,
  });

  final int id;
  final FocusedWindow window;
  DateTime lastSeenAt;
}
