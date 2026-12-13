import 'dart:io';

import 'input_device_entity.dart';

const _keyRepeatEventTypeBit = 1 << 20;

final class InputDeviceDatasource {
  const InputDeviceDatasource({
    this.devicesListPath = '/proc/bus/input/devices',
    this.eventFolderPath = '/dev/input',
  });

  final String devicesListPath;
  final String eventFolderPath;

  Future<List<InputDeviceEntity>> findKeyboardsAndMice() async {
    final devicesList = await File(devicesListPath).readAsString();

    return parseKeyboardsAndMice(devicesList);
  }

  List<InputDeviceEntity> parseKeyboardsAndMice(String devicesList) {
    final devices = <InputDeviceEntity>[];

    for (final deviceBlock in devicesList.split('\n\n')) {
      final lines = deviceBlock.split('\n');
      final name = _valueAfter('N: Name=', lines)?.replaceAll('"', '') ?? '';
      final handlers = (_valueAfter('H: Handlers=', lines) ?? '').split(' ');
      final eventTypes =
          int.tryParse(_valueAfter('B: EV=', lines) ?? '', radix: 16) ?? 0;
      final eventHandler = handlers
          .where((handler) => handler.startsWith('event'))
          .firstOrNull;

      final isKeyboard =
          handlers.contains('kbd') &&
          (eventTypes & _keyRepeatEventTypeBit) != 0;
      final isMouse = handlers.any((handler) => handler.startsWith('mouse'));
      final isKeyboardOrMouse = isKeyboard || isMouse;

      if (eventHandler != null && isKeyboardOrMouse) {
        devices.add(
          InputDeviceEntity(
            name: name,
            eventPath: '$eventFolderPath/$eventHandler',
          ),
        );
      }
    }

    return devices;
  }

  String? _valueAfter(String prefix, List<String> lines) {
    final line = lines.where((line) => line.startsWith(prefix)).firstOrNull;

    return line?.substring(prefix.length).trim();
  }
}
