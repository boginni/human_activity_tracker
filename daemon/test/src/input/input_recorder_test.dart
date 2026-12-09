import 'package:activity_daemon/src/input/input_recorder.dart';
import 'package:activity_daemon/src/tracking/tracking_switch.dart';
import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

void main() {
  late ActivityDatabase database;
  late TrackingSwitch trackingSwitch;
  late DateTime now;
  late InputRecorder recorder;

  final nineOClock = DateTime(2026, 12, 9, 9);

  setUp(() {
    database = const ActivityDatabaseConnector(databasePath: '').openInMemory();
    trackingSwitch = TrackingSwitch();
    now = nineOClock;
    recorder = InputRecorder(
      database.inputMinutes,
      trackingSwitch: trackingSwitch,
      currentTime: () => now,
    );
  });

  tearDown(() => database.close());

  List<InputMinute> recordedMinutes() => database.inputMinutes.findBetween(
    from: nineOClock,
    to: nineOClock.add(const Duration(hours: 1)),
  );

  test(
    'given counts in two different minutes when flushing then each minute gets its own row',
    () {
      recorder.addCounts(const InputCounts(keyPresses: 3));
      now = nineOClock.add(const Duration(seconds: 59));
      recorder.addCounts(const InputCounts(keyPresses: 2));
      now = nineOClock.add(const Duration(seconds: 61));
      recorder.addCounts(const InputCounts(mouseClicks: 1));

      recorder.flush();

      final [firstMinute, secondMinute] = recordedMinutes();
      expect(firstMinute.counts, const InputCounts(keyPresses: 5));
      expect(
        secondMinute.minuteStartedAt,
        nineOClock.add(const Duration(minutes: 1)),
      );
    },
  );

  test(
    'given tracking is paused when counts arrive then nothing is recorded',
    () {
      trackingSwitch.togglePaused();

      recorder.addCounts(const InputCounts(keyPresses: 3));
      recorder.flush();

      expect(recordedMinutes(), isEmpty);
    },
  );
}
