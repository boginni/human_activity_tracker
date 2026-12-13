import 'presence_state_enum.dart';

final class PresenceSpanEntity {
  const PresenceSpanEntity({
    required this.id,
    required this.state,
    required this.startedAt,
    required this.endedAt,
  });

  final int id;
  final PresenceStateEnum state;
  final DateTime startedAt;
  final DateTime endedAt;

  Duration get duration => endedAt.difference(startedAt);
}
