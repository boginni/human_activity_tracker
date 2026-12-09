import 'dart:io';

final class DaemonLog {
  const DaemonLog();

  void info(String message) => stderr.writeln('[info] $message');

  void error(String message) => stderr.writeln('[error] $message');
}
