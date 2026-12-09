import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:activity_database/activity_database.dart';

import '../logging/daemon_log.dart';
import '../logging/repeated_failure_log.dart';
import 'input_device.dart';
import 'input_device_finder.dart';
import 'input_device_reading_isolate.dart';

final class InputDeviceWatcher {
  InputDeviceWatcher(
    this._inputDeviceFinder,
    this._log, {
    required this.deviceAccessFailureLog,
    this.rescanInterval = const Duration(seconds: 30),
  });

  final InputDeviceFinder _inputDeviceFinder;
  final DaemonLog _log;
  final RepeatedFailureLog deviceAccessFailureLog;
  final Duration rescanInterval;
  final StreamController<InputCounts> _countsController =
      StreamController.broadcast();
  final Map<String, Isolate> _readingIsolatesByEventPath = {};
  final ReceivePort _countsPort = ReceivePort();
  Timer? _rescanTimer;

  Stream<InputCounts> get counts => _countsController.stream;

  Future<void> start() async {
    _countsPort.listen(
      (counts) => _countsController.add(counts as InputCounts),
    );
    await _startReadingNewDevices();
    _rescanTimer = Timer.periodic(
      rescanInterval,
      (_) => _startReadingNewDevices(),
    );
  }

  void stop() {
    _rescanTimer?.cancel();
    for (final isolate in _readingIsolatesByEventPath.values) {
      isolate.kill(priority: Isolate.immediate);
    }
    _readingIsolatesByEventPath.clear();
    _countsPort.close();
  }

  Future<void> _startReadingNewDevices() async {
    final devices = await _inputDeviceFinder.findKeyboardsAndMice();
    final newDevices = devices.where(
      (device) => !_readingIsolatesByEventPath.containsKey(device.eventPath),
    );

    for (final device in newDevices) {
      await _startReading(device);
    }
  }

  Future<void> _startReading(InputDevice device) async {
    try {
      File(device.eventPath).openSync().closeSync();
      deviceAccessFailureLog.reportSuccess();
    } on FileSystemException catch (error) {
      deviceAccessFailureLog.reportFailure(error);
      return;
    }

    final exitPort = ReceivePort();
    final isolate = await Isolate.spawn(
      readInputDevice,
      InputDeviceReadingRequest(
        eventPath: device.eventPath,
        countsPort: _countsPort.sendPort,
      ),
      onExit: exitPort.sendPort,
      debugName: 'input ${device.eventPath}',
    );
    _readingIsolatesByEventPath[device.eventPath] = isolate;
    _log.info('Counting input from ${device.name} (${device.eventPath})');

    unawaited(
      exitPort.first.then((_) {
        exitPort.close();
        _readingIsolatesByEventPath.remove(device.eventPath);
        _log.info('Stopped counting input from ${device.name}');
      }),
    );
  }
}
