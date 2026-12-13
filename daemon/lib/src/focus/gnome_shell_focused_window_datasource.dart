import 'package:dbus/dbus.dart';

import 'focused_window_entity.dart';
import 'focused_window_datasource.dart';

final class GnomeShellFocusedWindowDatasource
    implements FocusedWindowDatasource {
  const GnomeShellFocusedWindowDatasource(this._sessionBus);

  final DBusClient _sessionBus;

  @override
  Future<FocusedWindowEntity?> getFocusedWindow() async {
    final response = await _sessionBus.callMethod(
      destination: 'org.gnome.Shell',
      path: DBusObjectPath(
        '/io/github/humanactivitytracker/FocusedWindowEntity',
      ),
      interface: 'io.github.humanactivitytracker.FocusedWindowEntity',
      name: 'GetFocusedWindow',
      replySignature: DBusSignature('bsss'),
    );
    final [hasFocusedWindow, appId, appName, windowTitle] = response.values;

    if (!hasFocusedWindow.asBoolean()) return null;

    return FocusedWindowEntity(
      appId: appId.asString(),
      appName: appName.asString(),
      windowTitle: windowTitle.asString(),
    );
  }
}
