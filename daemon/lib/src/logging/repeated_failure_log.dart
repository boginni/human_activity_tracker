import 'daemon_log.dart';

final class RepeatedFailureLog {
  RepeatedFailureLog(this._log, {required this.sourceName});

  final DaemonLog _log;
  final String sourceName;
  bool _isFailing = false;

  void reportFailure(Object error) {
    if (_isFailing) return;

    _isFailing = true;
    _log.error('$sourceName failed: $error (repeats hidden until it recovers)');
  }

  void reportSuccess() {
    if (!_isFailing) return;

    _isFailing = false;
    _log.info('$sourceName recovered');
  }
}
