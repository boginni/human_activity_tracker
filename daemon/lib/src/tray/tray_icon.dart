import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';

import '../tracking/tracking_store.dart';
import 'status_notifier_item_object.dart';
import 'tray_menu_object.dart';

final class TrayIcon {
  TrayIcon(
    this._sessionBus, {
    required this.trackingStore,
    required void Function() onQuitClicked,
  }) : _menu = TrayMenuObject(
         trackingStore: trackingStore,
         onQuitClicked: onQuitClicked,
       ),
       _item = StatusNotifierItemObject(
         trackingStore: trackingStore,
         menuPath: DBusObjectPath('/MenuBar'),
       );

  final DBusClient _sessionBus;
  final TrackingStore trackingStore;
  final TrayMenuObject _menu;
  final StatusNotifierItemObject _item;
  StreamSubscription<bool>? _pausedChangesSubscription;

  Future<void> show() async {
    final itemBusName = 'org.kde.StatusNotifierItem-$pid-1';

    await _sessionBus.requestName(itemBusName);
    await _sessionBus.registerObject(_menu);
    await _sessionBus.registerObject(_item);
    await _sessionBus.callMethod(
      destination: 'org.kde.StatusNotifierWatcher',
      path: DBusObjectPath('/StatusNotifierWatcher'),
      interface: 'org.kde.StatusNotifierWatcher',
      name: 'RegisterStatusNotifierItem',
      values: [DBusString(itemBusName)],
      replySignature: DBusSignature(''),
    );

    _pausedChangesSubscription = trackingStore.pausedChanges.listen((_) async {
      await _menu.notifyLayoutChanged();
      await _item.notifyIconChanged();
    });
  }

  Future<void> hide() async {
    await _pausedChangesSubscription?.cancel();
  }
}
