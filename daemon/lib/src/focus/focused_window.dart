final class FocusedWindow {
  const FocusedWindow({
    required this.appId,
    required this.appName,
    required this.windowTitle,
  });

  final String appId;
  final String appName;
  final String windowTitle;

  @override
  bool operator ==(Object other) =>
      other is FocusedWindow &&
      other.appId == appId &&
      other.appName == appName &&
      other.windowTitle == windowTitle;

  @override
  int get hashCode => Object.hash(appId, appName, windowTitle);
}
