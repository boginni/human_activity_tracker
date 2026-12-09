import 'package:sqlite3/sqlite3.dart';

final class ActivityDatabaseMigrations {
  const ActivityDatabaseMigrations();

  static const List<String> _migrationsInOrder = [
    '''
    CREATE TABLE focus_spans (
      id INTEGER PRIMARY KEY,
      app_id TEXT NOT NULL,
      app_name TEXT NOT NULL,
      window_title TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      ended_at INTEGER NOT NULL
    );
    CREATE INDEX focus_spans_ended_at ON focus_spans (ended_at);

    CREATE TABLE presence_spans (
      id INTEGER PRIMARY KEY,
      state TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      ended_at INTEGER NOT NULL
    );
    CREATE INDEX presence_spans_ended_at ON presence_spans (ended_at);

    CREATE TABLE input_minutes (
      minute_started_at INTEGER PRIMARY KEY,
      key_presses INTEGER NOT NULL DEFAULT 0,
      mouse_clicks INTEGER NOT NULL DEFAULT 0,
      scroll_steps INTEGER NOT NULL DEFAULT 0,
      pointer_distance INTEGER NOT NULL DEFAULT 0
    );
    ''',
  ];

  int get latestVersion => _migrationsInOrder.length;

  void migrate(Database database) {
    final currentVersion = database.userVersion;

    for (var version = currentVersion; version < latestVersion; version++) {
      database.execute('BEGIN;');
      database.execute(_migrationsInOrder[version]);
      database.userVersion = version + 1;
      database.execute('COMMIT;');
    }
  }
}
