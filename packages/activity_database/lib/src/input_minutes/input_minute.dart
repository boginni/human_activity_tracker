import 'input_counts.dart';

final class InputMinute {
  const InputMinute({required this.minuteStartedAt, required this.counts});

  final DateTime minuteStartedAt;
  final InputCounts counts;
}
