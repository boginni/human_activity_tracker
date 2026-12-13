import 'dart:typed_data';

import 'package:activity_database/activity_database.dart';

/// Kernel `struct input_event` on 64-bit Linux: timeval (16 bytes), type u16,
/// code u16, value s32.
final class InputEventDecoder {
  static const int eventSizeInBytes = 24;

  static const int _keyEventType = 0x01;
  static const int _relativeAxisEventType = 0x02;
  static const int _keyPressedValue = 1;
  static const int _firstButtonCode = 0x100;
  static const int _firstMouseButtonCode = 0x110;
  static const int _lastMouseButtonCode = 0x117;
  static const int _firstKeyCodeAfterButtons = 0x160;
  static const int _firstExtraButtonCode = 0x2c0;
  static const int _relativeXAxisCode = 0x00;
  static const int _relativeYAxisCode = 0x01;
  static const int _horizontalWheelCode = 0x06;
  static const int _verticalWheelCode = 0x08;

  final List<int> _incompleteEventBytes = [];

  InputCountsEntity decode(List<int> chunk) {
    final bytes = Uint8List.fromList([..._incompleteEventBytes, ...chunk]);
    final completeEventCount = bytes.length ~/ eventSizeInBytes;
    final data = ByteData.sublistView(bytes);
    var counts = const InputCountsEntity();

    for (var index = 0; index < completeEventCount; index++) {
      final offset = index * eventSizeInBytes;

      counts += _countsForEvent(
        type: data.getUint16(offset + 16, Endian.little),
        code: data.getUint16(offset + 18, Endian.little),
        value: data.getInt32(offset + 20, Endian.little),
      );
    }

    _incompleteEventBytes
      ..clear()
      ..addAll(bytes.sublist(completeEventCount * eventSizeInBytes));

    return counts;
  }

  InputCountsEntity _countsForEvent({
    required int type,
    required int code,
    required int value,
  }) {
    final isPress = type == _keyEventType && value == _keyPressedValue;
    final isKeyboardKey =
        (code > 0 && code < _firstButtonCode) ||
        (code >= _firstKeyCodeAfterButtons && code < _firstExtraButtonCode);
    final isMouseButton =
        code >= _firstMouseButtonCode && code <= _lastMouseButtonCode;
    final isRelativeMotion = type == _relativeAxisEventType;

    if (isPress && isKeyboardKey) {
      return const InputCountsEntity(keyPresses: 1);
    }

    if (isPress && isMouseButton) {
      return const InputCountsEntity(mouseClicks: 1);
    }

    if (!isRelativeMotion) {
      return const InputCountsEntity();
    }

    return switch (code) {
      _verticalWheelCode ||
      _horizontalWheelCode => InputCountsEntity(scrollSteps: value.abs()),
      _relativeXAxisCode ||
      _relativeYAxisCode => InputCountsEntity(pointerDistance: value.abs()),
      _ => const InputCountsEntity(),
    };
  }
}
