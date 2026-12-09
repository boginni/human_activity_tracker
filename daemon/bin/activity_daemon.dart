import 'dart:async';
import 'dart:io';

import 'package:activity_daemon/src/activity_daemon.dart';
import 'package:activity_daemon/src/focus/focus_recorder.dart';
import 'package:activity_daemon/src/focus/gnome_shell_focused_window_datasource.dart';
import 'package:activity_daemon/src/input/input_device_finder.dart';
import 'package:activity_daemon/src/input/input_device_watcher.dart';
import 'package:activity_daemon/src/input/input_recorder.dart';
import 'package:activity_daemon/src/logging/daemon_log.dart';
import 'package:activity_daemon/src/logging/repeated_failure_log.dart';
import 'package:activity_daemon/src/presence/gnome_presence_datasource.dart';
import 'package:activity_daemon/src/presence/presence_recorder.dart';
import 'package:activity_daemon/src/tracking/tracking_switch.dart';
import 'package:activity_daemon/src/tray/tray_icon.dart';
import 'package:activity_database/activity_database.dart';
import 'package:dbus/dbus.dart';

Future<void> main() async {
  const log = DaemonLog();
  final sessionBus = DBusClient.session();

  final singleInstanceReply = await sessionBus.requestName(
    'io.github.humanactivitytracker.Daemon',
    flags: {DBusRequestNameFlag.doNotQueue},
  );
  if (singleInstanceReply != DBusRequestNameReply.primaryOwner) {
    log.error('Another activity daemon is already running.');
    await sessionBus.close();
    exit(1);
  }

  final location = ActivityDatabaseLocation(environment: Platform.environment);
  final database = ActivityDatabaseConnector(
    databasePath: location.databasePath,
  ).openForWriting();
  final trackingSwitch = TrackingSwitch();

  final inputRecorder = InputRecorder(
    database.inputMinutes,
    trackingSwitch: trackingSwitch,
  );
  final inputDeviceWatcher = InputDeviceWatcher(
    const InputDeviceFinder(),
    log,
    deviceAccessFailureLog: RepeatedFailureLog(
      log,
      sourceName: 'Input device access (is your user in the "input" group?)',
    ),
  );
  final daemon = ActivityDaemon(
    PresenceRecorder(
      GnomePresenceDatasource(sessionBus),
      database.presenceSpans,
      trackingSwitch: trackingSwitch,
    ),
    FocusRecorder(
      GnomeShellFocusedWindowDatasource(sessionBus),
      database.focusSpans,
    ),
    inputRecorder,
    presenceFailureLog: RepeatedFailureLog(
      log,
      sourceName: 'Presence (GNOME idle monitor)',
    ),
    focusFailureLog: RepeatedFailureLog(
      log,
      sourceName: 'Focused window (is the GNOME extension enabled?)',
    ),
    inputFailureLog: RepeatedFailureLog(log, sourceName: 'Input counts'),
  );
  final trayIcon = TrayIcon(
    sessionBus,
    trackingSwitch: trackingSwitch,
    onQuitClicked: daemon.stop,
  );

  inputDeviceWatcher.counts.listen(inputRecorder.addCounts);
  ProcessSignal.sigterm.watch().listen((_) => daemon.stop());
  ProcessSignal.sigint.watch().listen((_) => daemon.stop());

  await inputDeviceWatcher.start();
  try {
    await trayIcon.show();
  } catch (error) {
    log.error('Tray icon unavailable: $error');
  }

  log.info('Recording to ${location.databasePath}');
  await daemon.run();

  inputDeviceWatcher.stop();
  await trayIcon.hide();
  database.close();
  await sessionBus.close();
  log.info('Stopped');
  exit(0);
}
