# activity_database

Local SQLite store for the activity tracker. The collector daemon writes to it and
the Flutter app reads from it; both go through this package so the schema has one
source of truth.

## Tables

| Table | One row is | Written as |
| --- | --- | --- |
| `focus_spans` | A stretch of time one window was focused (app id, app name, window title) | Inserted on focus change, `ended_at` extended on each heartbeat |
| `presence_spans` | A stretch of time in one state: `active`, `idle`, `locked`, `paused` | Same as focus spans |
| `input_minutes` | Key presses, mouse clicks, scroll steps and pointer distance in one minute | Counts added with an upsert |

Times are Unix milliseconds. Gaps between spans mean the collector was not running
(machine off or asleep). The database never stores which keys were pressed.

## Usage

```dart
final location = ActivityDatabaseLocation(environment: Platform.environment);
final connector = ActivityDatabaseConnector(databasePath: location.databasePath);

final writer = connector.openForWriting(); // creates the file and migrates; one writer only
final reader = connector.openForReading(); // read-only, safe while the writer runs (WAL)
```

Default location: `$XDG_DATA_HOME/human_activity_tracker/activity.db`
(`~/.local/share/...` when unset).

## Schema changes

Append a migration to `ActivityDatabaseMigrations`; never edit one that shipped.
The version is kept in SQLite's `user_version`.
