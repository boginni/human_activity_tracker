import 'package:sqlite3/sqlite3.dart';

import 'focus_spans/focus_span_datasource.dart';
import 'input_minutes/input_minute_datasource.dart';
import 'presence_spans/presence_span_datasource.dart';

final class ActivityDatabase {
  ActivityDatabase(this._database)
    : focusSpans = FocusSpanDatasource(_database),
      presenceSpans = PresenceSpanDatasource(_database),
      inputMinutes = InputMinuteDatasource(_database);

  final Database _database;
  final FocusSpanDatasource focusSpans;
  final PresenceSpanDatasource presenceSpans;
  final InputMinuteDatasource inputMinutes;

  void close() => _database.close();
}
