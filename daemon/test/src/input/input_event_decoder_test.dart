import 'dart:typed_data';

import 'package:activity_daemon/src/input/input_event_decoder.dart';
import 'package:activity_database/activity_database.dart';
import 'package:test/test.dart';

List<int> inputEventBytes({
  required int type,
  required int code,
  required int value,
}) {
  final data = ByteData(InputEventDecoder.eventSizeInBytes)
    ..setUint16(16, type, Endian.little)
    ..setUint16(18, code, Endian.little)
    ..setInt32(20, value, Endian.little);

  return data.buffer.asUint8List();
}

void main() {
  const keyEvent = 0x01;
  const relativeEvent = 0x02;
  const keyA = 30;
  const leftMouseButton = 0x110;
  const pressed = 1;
  const released = 0;
  const autoRepeated = 2;

  test(
    'given press, repeat and release of a key when decoding then one key press is counted',
    () {
      final bytes = [
        ...inputEventBytes(type: keyEvent, code: keyA, value: pressed),
        ...inputEventBytes(type: keyEvent, code: keyA, value: autoRepeated),
        ...inputEventBytes(type: keyEvent, code: keyA, value: released),
      ];

      expect(
        InputEventDecoder().decode(bytes),
        const InputCountsEntity(keyPresses: 1),
      );
    },
  );

  test(
    'given a mouse click, wheel steps and motion when decoding then each lands in its own count',
    () {
      final bytes = [
        ...inputEventBytes(
          type: keyEvent,
          code: leftMouseButton,
          value: pressed,
        ),
        ...inputEventBytes(type: relativeEvent, code: 0x08, value: -2),
        ...inputEventBytes(type: relativeEvent, code: 0x00, value: 5),
        ...inputEventBytes(type: relativeEvent, code: 0x01, value: -3),
      ];

      expect(
        InputEventDecoder().decode(bytes),
        const InputCountsEntity(
          mouseClicks: 1,
          scrollSteps: 2,
          pointerDistance: 8,
        ),
      );
    },
  );

  test(
    'given an event split across two chunks when decoding then it is counted once the second chunk arrives',
    () {
      final bytes = inputEventBytes(type: keyEvent, code: keyA, value: pressed);
      final decoder = InputEventDecoder();

      final firstHalfCounts = decoder.decode(bytes.sublist(0, 10));
      final secondHalfCounts = decoder.decode(bytes.sublist(10));

      expect(firstHalfCounts, const InputCountsEntity());
      expect(secondHalfCounts, const InputCountsEntity(keyPresses: 1));
    },
  );
}
