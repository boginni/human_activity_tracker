final class FocusedWindowEntity {
  const FocusedWindowEntity({
    required this.appId,
    required this.appName,
    required this.windowTitle,
  });

  final String appId;
  final String appName;
  final String windowTitle;

  @override
  bool operator ==(Object other) =>
      other is FocusedWindowEntity &&
      other.appId == appId &&
      other.appName == appName &&
      other.windowTitle == windowTitle;

  @override
  int get hashCode => Object.hash(appId, appName, windowTitle);
}
