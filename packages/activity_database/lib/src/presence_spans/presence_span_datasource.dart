import 'package:sqlite3/sqlite3.dart';

import 'presence_span_entity.dart';
import 'presence_state_enum.dart';

final class PresenceSpanDatasource {
  const PresenceSpanDatasource(this._database);

  final Database _database;

  int insert({
    required PresenceStateEnum state,
    required DateTime startedAt,
    required DateTime endedAt,
  }) {
    _database.execute(
      'INSERT INTO presence_spans (state, started_at, ended_at) VALUES (?, ?, ?);',
      [
        state.name,
        startedAt.millisecondsSinceEpoch,
        endedAt.millisecondsSinceEpoch,
      ],
    );

    return _database.lastInsertRowId;
  }

  void updateEndedAt({required int id, required DateTime endedAt}) {
    _database.execute(
      'UPDATE presence_spans SET ended_at = ? WHERE id = ?;',
      [endedAt.millisecondsSinceEpoch, id],
    );
  }

  List<PresenceSpanEntity> findOverlapping({
    required DateTime from,
    required DateTime to,
  }) {
    final rows = _database.select(
      'SELECT * FROM presence_spans WHERE ended_at > ? AND started_at < ? '
      'ORDER BY started_at;',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );

    return [
      for (final row in rows)
        PresenceSpanEntity(
          id: row['id'] as int,
          state: PresenceStateEnum.values.byName(row['state'] as String),
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            row['started_at'] as int,
          ),
          endedAt: DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int),
        ),
    ];
  }
}
