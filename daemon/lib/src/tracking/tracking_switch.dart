import 'dart:async';

final class TrackingSwitch {
  final StreamController<bool> _pausedChanges = StreamController.broadcast();
  bool _isPaused = false;

  bool get isPaused => _isPaused;

  Stream<bool> get pausedChanges => _pausedChanges.stream;

  void togglePaused() {
    _isPaused = !_isPaused;
    _pausedChanges.add(_isPaused);
  }
}
