import 'package:activity_database/activity_database.dart';

final class OpenPresenceSpanEntity {
  const OpenPresenceSpanEntity({
    required this.id,
    required this.state,
    required this.startedAt,
    required this.lastSeenAt,
  });

  final int id;
  final PresenceStateEnum state;
  final DateTime startedAt;
  final DateTime lastSeenAt;

  OpenPresenceSpanEntity seenAt(DateTime seenAt) => OpenPresenceSpanEntity(
    id: id,
    state: state,
    startedAt: startedAt,
    lastSeenAt: seenAt,
  );
}
