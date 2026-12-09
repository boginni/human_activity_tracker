import 'package:sqlite3/sqlite3.dart';

import 'focus_spans/focus_span_table.dart';
import 'input_minutes/input_minute_table.dart';
import 'presence_spans/presence_span_table.dart';

final class ActivityDatabase {
  ActivityDatabase(this._database)
    : focusSpans = FocusSpanTable(_database),
      presenceSpans = PresenceSpanTable(_database),
      inputMinutes = InputMinuteTable(_database);

  final Database _database;
  final FocusSpanTable focusSpans;
  final PresenceSpanTable presenceSpans;
  final InputMinuteTable inputMinutes;

  void close() => _database.close();
}
