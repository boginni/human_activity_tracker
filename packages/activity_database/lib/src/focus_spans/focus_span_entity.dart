final class FocusSpanEntity {
  const FocusSpanEntity({
    required this.id,
    required this.appId,
    required this.appName,
    required this.windowTitle,
    required this.startedAt,
    required this.endedAt,
  });

  final int id;
  final String appId;
  final String appName;
  final String windowTitle;
  final DateTime startedAt;
  final DateTime endedAt;

  Duration get duration => endedAt.difference(startedAt);
}
