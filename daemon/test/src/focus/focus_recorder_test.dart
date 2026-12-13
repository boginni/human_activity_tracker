import 'package:activity_daemon/src/focus/focus_recorder.dart';
import 'package:activity_daemon/src/focus/focused_window_entity.dart';
import 'package:activity_daemon/src/focus/focused_window_datasource.dart';
import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

final class FakeFocusedWindowDatasource implements FocusedWindowDatasource {
  FocusedWindowEntity? focusedWindow;

  @override
  Future<FocusedWindowEntity?> getFocusedWindow() async => focusedWindow;
}

void main() {
  late ActivityDatabase database;
  late FakeFocusedWindowDatasource datasource;
  late FocusRecorder recorder;

  const editor = FocusedWindowEntity(
    appId: 'code.desktop',
    appName: 'Code',
    windowTitle: 'main.dart',
  );
  const browser = FocusedWindowEntity(
    appId: 'firefox.desktop',
    appName: 'Firefox',
    windowTitle: 'News',
  );
  final start = DateTime(2026, 12, 9, 9);
  DateTime secondsAfterStart(int seconds) =>
      start.add(Duration(seconds: seconds));

  setUp(() {
    database = const ActivityDatabaseConnector(databasePath: '').openInMemory();
    datasource = FakeFocusedWindowDatasource();
    recorder = FocusRecorder(datasource, database.focusSpans);
  });

  tearDown(() => database.close());

  List<FocusSpanEntity> recordedSpans() => database.focusSpans.findOverlapping(
    from: start.subtract(const Duration(hours: 1)),
    to: start.add(const Duration(hours: 1)),
  );

  test(
    'given the same window on consecutive heartbeats when recording then one span grows',
    () async {
      datasource.focusedWindow = editor;

      await recorder.recordHeartbeat(secondsAfterStart(0));
      await recorder.recordHeartbeat(secondsAfterStart(2));
      await recorder.recordHeartbeat(secondsAfterStart(4));

      expect(recordedSpans().single.duration, const Duration(seconds: 4));
    },
  );

  test(
    'given a window switch when recording then the new span starts where the previous was last seen',
    () async {
      datasource.focusedWindow = editor;
      await recorder.recordHeartbeat(secondsAfterStart(0));
      await recorder.recordHeartbeat(secondsAfterStart(2));

      datasource.focusedWindow = browser;
      await recorder.recordHeartbeat(secondsAfterStart(4));

      final [editorSpan, browserSpan] = recordedSpans();
      expect(editorSpan.endedAt, secondsAfterStart(2));
      expect(browserSpan.startedAt, secondsAfterStart(2));
      expect(browserSpan.endedAt, secondsAfterStart(4));
    },
  );

  test(
    'given a heartbeat gap longer than allowed when recording then a new span starts instead of bridging it',
    () async {
      datasource.focusedWindow = editor;
      await recorder.recordHeartbeat(secondsAfterStart(0));

      await recorder.recordHeartbeat(secondsAfterStart(600));

      expect(recordedSpans(), hasLength(2));
      expect(recordedSpans().last.startedAt, secondsAfterStart(600));
    },
  );
}
