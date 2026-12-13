import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

void main() {
  late ActivityDatabase database;

  setUp(() {
    database = const ActivityDatabaseConnector(databasePath: '').openInMemory();
  });

  tearDown(() => database.close());

  final nineOClock = DateTime(2026, 12, 9, 9);
  final tenOClock = DateTime(2026, 12, 9, 10);
  final elevenOClock = DateTime(2026, 12, 9, 11);

  test(
    'given a focus span when its end is updated then it is read back with the new end',
    () {
      final id = database.focusSpans.insert(
        appId: 'firefox.desktop',
        appName: 'Firefox',
        windowTitle: 'News',
        startedAt: nineOClock,
        endedAt: nineOClock,
      );

      database.focusSpans.updateEndedAt(id: id, endedAt: tenOClock);
      final spans = database.focusSpans.findOverlapping(
        from: nineOClock,
        to: elevenOClock,
      );

      expect(spans.single.appName, 'Firefox');
      expect(spans.single.duration, const Duration(hours: 1));
    },
  );

  test(
    'given spans before and after a range when finding overlapping then only the ones crossing it return',
    () {
      database.presenceSpans.insert(
        state: PresenceStateEnum.active,
        startedAt: nineOClock.subtract(const Duration(hours: 2)),
        endedAt: nineOClock,
      );
      database.presenceSpans.insert(
        state: PresenceStateEnum.idle,
        startedAt: nineOClock.subtract(const Duration(minutes: 30)),
        endedAt: tenOClock,
      );

      final spans = database.presenceSpans.findOverlapping(
        from: nineOClock,
        to: elevenOClock,
      );

      expect(spans.single.state, PresenceStateEnum.idle);
    },
  );

  test(
    'given counts added twice to the same minute when reading then they are summed',
    () {
      database.inputMinutes.addCounts(
        minuteStartedAt: nineOClock,
        counts: const InputCountsEntity(keyPresses: 10, mouseClicks: 1),
      );
      database.inputMinutes.addCounts(
        minuteStartedAt: nineOClock,
        counts: const InputCountsEntity(keyPresses: 5, scrollSteps: 3),
      );

      final minutes = database.inputMinutes.findBetween(
        from: nineOClock,
        to: tenOClock,
      );

      expect(
        minutes.single.counts,
        const InputCountsEntity(keyPresses: 15, mouseClicks: 1, scrollSteps: 3),
      );
    },
  );

  test(
    'given no XDG_DATA_HOME when resolving the location then it falls back to the home share folder',
    () {
      const location = ActivityDatabaseSettings(
        environment: {'HOME': '/home/someone'},
      );

      expect(
        location.databasePath,
        '/home/someone/.local/share/human_activity_tracker/activity.db',
      );
    },
  );
}
