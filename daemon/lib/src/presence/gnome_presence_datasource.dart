import 'package:dbus/dbus.dart';

import 'presence_datasource.dart';

final class GnomePresenceDatasource implements PresenceDatasource {
  const GnomePresenceDatasource(this._sessionBus);

  final DBusClient _sessionBus;

  @override
  Future<Duration> getIdleTime() async {
    final response = await _sessionBus.callMethod(
      destination: 'org.gnome.Mutter.IdleMonitor',
      path: DBusObjectPath('/org/gnome/Mutter/IdleMonitor/Core'),
      interface: 'org.gnome.Mutter.IdleMonitor',
      name: 'GetIdletime',
      replySignature: DBusSignature('t'),
    );

    return Duration(milliseconds: response.values.single.asUint64());
  }

  @override
  Future<bool> isScreenLocked() async {
    final response = await _sessionBus.callMethod(
      destination: 'org.gnome.ScreenSaver',
      path: DBusObjectPath('/org/gnome/ScreenSaver'),
      interface: 'org.gnome.ScreenSaver',
      name: 'GetActive',
      replySignature: DBusSignature('b'),
    );

    return response.values.single.asBoolean();
  }
}
