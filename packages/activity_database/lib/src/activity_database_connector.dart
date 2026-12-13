import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'activity_database.dart';
import 'schema/activity_database_migrations.dart';

final class ActivityDatabaseConnector {
  const ActivityDatabaseConnector({
    required this.databasePath,
    this.busyTimeout = const Duration(seconds: 5),
  });

  final String databasePath;
  final Duration busyTimeout;

  ActivityDatabase openForWriting() {
    Directory(File(databasePath).parent.path).createSync(recursive: true);

    final database = sqlite3.open(databasePath);

    database.execute('PRAGMA journal_mode = WAL;');
    database.execute('PRAGMA synchronous = NORMAL;');
    database.execute('PRAGMA busy_timeout = ${busyTimeout.inMilliseconds};');
    const ActivityDatabaseMigrations().migrate(database);

    return ActivityDatabase(database);
  }

  ActivityDatabase openForReading() {
    final database = sqlite3.open(databasePath, mode: OpenMode.readOnly);

    database.execute('PRAGMA busy_timeout = ${busyTimeout.inMilliseconds};');

    return ActivityDatabase(database);
  }

  ActivityDatabase openInMemory() {
    final database = sqlite3.openInMemory();

    const ActivityDatabaseMigrations().migrate(database);

    return ActivityDatabase(database);
  }
}
