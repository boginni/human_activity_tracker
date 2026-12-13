import 'package:activity_daemon/src/presence/presence_datasource.dart';
import 'package:activity_daemon/src/presence/presence_recorder.dart';
import 'package:activity_daemon/src/tracking/tracking_store.dart';
import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

final class FakePresenceDatasource implements PresenceDatasource {
  Duration idleTime = Duration.zero;
  bool isLocked = false;

  @override
  Future<Duration> getIdleTime() async => idleTime;

  @override
  Future<bool> isScreenLocked() async => isLocked;
}

void main() {
  late ActivityDatabase database;
  late FakePresenceDatasource datasource;
  late TrackingStore trackingStore;
  late PresenceRecorder recorder;

  final start = DateTime(2026, 12, 9, 9);
  DateTime secondsAfterStart(int seconds) =>
      start.add(Duration(seconds: seconds));

  setUp(() {
    database = const ActivityDatabaseConnector(databasePath: '').openInMemory();
    datasource = FakePresenceDatasource();
    trackingStore = TrackingStore();
    recorder = PresenceRecorder(
      datasource,
      database.presenceSpans,
      trackingStore: trackingStore,
      idleThreshold: const Duration(seconds: 60),
    );
  });

  tearDown(() => database.close());

  List<PresenceSpanEntity> recordedSpans() =>
      database.presenceSpans.findOverlapping(
        from: start.subtract(const Duration(hours: 1)),
        to: start.add(const Duration(hours: 1)),
      );

  test(
    'given the user stops touching input when idle is detected then the active span is cut back to when idle began',
    () async {
      for (var second = 0; second <= 100; second += 2) {
        datasource.idleTime = Duration(seconds: second > 30 ? second - 30 : 0);
        await recorder.recordHeartbeat(secondsAfterStart(second));
      }

      final [activeSpan, idleSpan] = recordedSpans();
      expect(activeSpan.state, PresenceStateEnum.active);
      expect(activeSpan.endedAt, secondsAfterStart(30));
      expect(idleSpan.state, PresenceStateEnum.idle);
      expect(idleSpan.startedAt, secondsAfterStart(30));
      expect(idleSpan.endedAt, secondsAfterStart(100));
    },
  );

  test(
    'given the screen is locked while idle when recording then locked wins',
    () async {
      datasource
        ..idleTime = const Duration(minutes: 10)
        ..isLocked = true;

      final state = await recorder.recordHeartbeat(secondsAfterStart(0));

      expect(state, PresenceStateEnum.locked);
    },
  );

  test(
    'given tracking is paused when recording then the state is paused without asking the datasource',
    () async {
      trackingStore.togglePaused();

      final state = await recorder.recordHeartbeat(secondsAfterStart(0));

      expect(state, PresenceStateEnum.paused);
      expect(recordedSpans().single.state, PresenceStateEnum.paused);
    },
  );
}
