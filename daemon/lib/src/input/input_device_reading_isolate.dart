import 'dart:io';
import 'dart:isolate';

import 'package:activity_database/activity_database.dart';

import 'input_event_decoder.dart';

final class InputDeviceReadingParams {
  const InputDeviceReadingParams({
    required this.eventPath,
    required this.countsPort,
    this.pointerOnlySendInterval = const Duration(milliseconds: 250),
  });

  final String eventPath;
  final SendPort countsPort;
  final Duration pointerOnlySendInterval;
}

/// Runs in its own isolate because evdev reads block; the key codes never
/// leave this isolate, only counts do.
void readInputDevice(InputDeviceReadingParams request) {
  final device = File(request.eventPath).openSync();
  final decoder = InputEventDecoder();
  final sendTimer = Stopwatch()..start();
  var pendingCounts = const InputCountsEntity();

  while (true) {
    final chunk = device.readSync(InputEventDecoder.eventSizeInBytes * 64);

    if (chunk.isEmpty) break;

    pendingCounts += decoder.decode(chunk);

    final hasDiscreteInput =
        pendingCounts.keyPresses > 0 ||
        pendingCounts.mouseClicks > 0 ||
        pendingCounts.scrollSteps > 0;
    final isPointerOnlySendDue =
        sendTimer.elapsed >= request.pointerOnlySendInterval;
    final shouldSend =
        !pendingCounts.isEmpty && (hasDiscreteInput || isPointerOnlySendDue);

    if (shouldSend) {
      request.countsPort.send(pendingCounts);
      pendingCounts = const InputCountsEntity();
      sendTimer.reset();
    }
  }

  device.closeSync();
}
