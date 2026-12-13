import 'package:activity_daemon/src/input/input_recorder.dart';
import 'package:activity_daemon/src/tracking/tracking_store.dart';
import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

void main() {
  late ActivityDatabase database;
  late TrackingStore trackingStore;
  late DateTime now;
  late InputRecorder recorder;

  final nineOClock = DateTime(2026, 12, 9, 9);

  setUp(() {
    database = const ActivityDatabaseConnector(databasePath: '').openInMemory();
    trackingStore = TrackingStore();
    now = nineOClock;
    recorder = InputRecorder(
      database.inputMinutes,
      trackingStore: trackingStore,
      currentTime: () => now,
    );
  });

  tearDown(() => database.close());

  List<InputMinuteEntity> recordedMinutes() =>
      database.inputMinutes.findBetween(
        from: nineOClock,
        to: nineOClock.add(const Duration(hours: 1)),
      );

  test(
    'given counts in two different minutes when flushing then each minute gets its own row',
    () {
      recorder.addCounts(const InputCountsEntity(keyPresses: 3));
      now = nineOClock.add(const Duration(seconds: 59));
      recorder.addCounts(const InputCountsEntity(keyPresses: 2));
      now = nineOClock.add(const Duration(seconds: 61));
      recorder.addCounts(const InputCountsEntity(mouseClicks: 1));

      recorder.flush();

      final [firstMinute, secondMinute] = recordedMinutes();
      expect(firstMinute.counts, const InputCountsEntity(keyPresses: 5));
      expect(
        secondMinute.minuteStartedAt,
        nineOClock.add(const Duration(minutes: 1)),
      );
    },
  );

  test(
    'given tracking is paused when counts arrive then nothing is recorded',
    () {
      trackingStore.togglePaused();

      recorder.addCounts(const InputCountsEntity(keyPresses: 3));
      recorder.flush();

      expect(recordedMinutes(), isEmpty);
    },
  );
}
