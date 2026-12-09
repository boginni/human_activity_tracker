final class InputCounts {
  const InputCounts({
    this.keyPresses = 0,
    this.mouseClicks = 0,
    this.scrollSteps = 0,
    this.pointerDistance = 0,
  });

  final int keyPresses;
  final int mouseClicks;
  final int scrollSteps;
  final int pointerDistance;

  bool get isEmpty =>
      keyPresses == 0 &&
      mouseClicks == 0 &&
      scrollSteps == 0 &&
      pointerDistance == 0;

  InputCounts operator +(InputCounts other) => InputCounts(
    keyPresses: keyPresses + other.keyPresses,
    mouseClicks: mouseClicks + other.mouseClicks,
    scrollSteps: scrollSteps + other.scrollSteps,
    pointerDistance: pointerDistance + other.pointerDistance,
  );

  @override
  bool operator ==(Object other) =>
      other is InputCounts &&
      other.keyPresses == keyPresses &&
      other.mouseClicks == mouseClicks &&
      other.scrollSteps == scrollSteps &&
      other.pointerDistance == pointerDistance;

  @override
  int get hashCode =>
      Object.hash(keyPresses, mouseClicks, scrollSteps, pointerDistance);

  @override
  String toString() =>
      'InputCounts(keyPresses: $keyPresses, mouseClicks: $mouseClicks, '
      'scrollSteps: $scrollSteps, pointerDistance: $pointerDistance)';
}
