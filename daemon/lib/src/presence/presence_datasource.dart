abstract interface class PresenceDatasource {
  Future<Duration> getIdleTime();

  Future<bool> isScreenLocked();
}
