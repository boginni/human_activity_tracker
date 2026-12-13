import 'package:sqlite3/sqlite3.dart';

import 'focus_span_entity.dart';

final class FocusSpanDatasource {
  const FocusSpanDatasource(this._database);

  final Database _database;

  int insert({
    required String appId,
    required String appName,
    required String windowTitle,
    required DateTime startedAt,
    required DateTime endedAt,
  }) {
    _database.execute(
      'INSERT INTO focus_spans (app_id, app_name, window_title, started_at, ended_at) '
      'VALUES (?, ?, ?, ?, ?);',
      [
        appId,
        appName,
        windowTitle,
        startedAt.millisecondsSinceEpoch,
        endedAt.millisecondsSinceEpoch,
      ],
    );

    return _database.lastInsertRowId;
  }

  void updateEndedAt({required int id, required DateTime endedAt}) {
    _database.execute(
      'UPDATE focus_spans SET ended_at = ? WHERE id = ?;',
      [endedAt.millisecondsSinceEpoch, id],
    );
  }

  List<FocusSpanEntity> findOverlapping({
    required DateTime from,
    required DateTime to,
  }) {
    final rows = _database.select(
      'SELECT * FROM focus_spans WHERE ended_at > ? AND started_at < ? '
      'ORDER BY started_at;',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );

    return [
      for (final row in rows)
        FocusSpanEntity(
          id: row['id'] as int,
          appId: row['app_id'] as String,
          appName: row['app_name'] as String,
          windowTitle: row['window_title'] as String,
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            row['started_at'] as int,
          ),
          endedAt: DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int),
        ),
    ];
  }
}
