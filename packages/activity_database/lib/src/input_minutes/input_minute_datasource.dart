import 'package:sqlite3/sqlite3.dart';

import 'input_counts_entity.dart';
import 'input_minute_entity.dart';

final class InputMinuteDatasource {
  const InputMinuteDatasource(this._database);

  final Database _database;

  void addCounts({
    required DateTime minuteStartedAt,
    required InputCountsEntity counts,
  }) {
    _database.execute(
      '''
      INSERT INTO input_minutes (minute_started_at, key_presses, mouse_clicks, scroll_steps, pointer_distance)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT (minute_started_at) DO UPDATE SET
        key_presses = key_presses + excluded.key_presses,
        mouse_clicks = mouse_clicks + excluded.mouse_clicks,
        scroll_steps = scroll_steps + excluded.scroll_steps,
        pointer_distance = pointer_distance + excluded.pointer_distance;
      ''',
      [
        minuteStartedAt.millisecondsSinceEpoch,
        counts.keyPresses,
        counts.mouseClicks,
        counts.scrollSteps,
        counts.pointerDistance,
      ],
    );
  }

  List<InputMinuteEntity> findBetween({
    required DateTime from,
    required DateTime to,
  }) {
    final rows = _database.select(
      'SELECT * FROM input_minutes WHERE minute_started_at >= ? AND minute_started_at < ? '
      'ORDER BY minute_started_at;',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );

    return [
      for (final row in rows)
        InputMinuteEntity(
          minuteStartedAt: DateTime.fromMillisecondsSinceEpoch(
            row['minute_started_at'] as int,
          ),
          counts: InputCountsEntity(
            keyPresses: row['key_presses'] as int,
            mouseClicks: row['mouse_clicks'] as int,
            scrollSteps: row['scroll_steps'] as int,
            pointerDistance: row['pointer_distance'] as int,
          ),
        ),
    ];
  }
}
