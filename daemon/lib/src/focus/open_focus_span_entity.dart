import 'focused_window_entity.dart';

final class OpenFocusSpanEntity {
  const OpenFocusSpanEntity({
    required this.id,
    required this.window,
    required this.lastSeenAt,
  });

  final int id;
  final FocusedWindowEntity window;
  final DateTime lastSeenAt;

  OpenFocusSpanEntity seenAt(DateTime seenAt) => OpenFocusSpanEntity(
    id: id,
    window: window,
    lastSeenAt: seenAt,
  );
}
