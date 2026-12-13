import 'input_counts_entity.dart';

final class InputMinuteEntity {
  const InputMinuteEntity({
    required this.minuteStartedAt,
    required this.counts,
  });

  final DateTime minuteStartedAt;
  final InputCountsEntity counts;
}
