import 'package:path/path.dart' as p;

final class ActivityDatabaseLocation {
  const ActivityDatabaseLocation({
    required this.environment,
    this.applicationFolderName = 'human_activity_tracker',
    this.databaseFileName = 'activity.db',
  });

  final Map<String, String> environment;
  final String applicationFolderName;
  final String databaseFileName;

  String get databasePath {
    final xdgDataHome = environment['XDG_DATA_HOME'] ?? '';
    final homeFolder = environment['HOME'] ?? '';
    final dataFolder = xdgDataHome.isNotEmpty
        ? xdgDataHome
        : p.join(homeFolder, '.local', 'share');

    return p.join(dataFolder, applicationFolderName, databaseFileName);
  }
}
