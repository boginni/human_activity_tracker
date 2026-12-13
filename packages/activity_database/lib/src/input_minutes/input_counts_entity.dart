final class InputCountsEntity {
  const InputCountsEntity({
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

  InputCountsEntity operator +(InputCountsEntity otherCounts) =>
      InputCountsEntity(
        keyPresses: keyPresses + otherCounts.keyPresses,
        mouseClicks: mouseClicks + otherCounts.mouseClicks,
        scrollSteps: scrollSteps + otherCounts.scrollSteps,
        pointerDistance: pointerDistance + otherCounts.pointerDistance,
      );

  @override
  bool operator ==(Object other) =>
      other is InputCountsEntity &&
      other.keyPresses == keyPresses &&
      other.mouseClicks == mouseClicks &&
      other.scrollSteps == scrollSteps &&
      other.pointerDistance == pointerDistance;

  @override
  int get hashCode =>
      Object.hash(keyPresses, mouseClicks, scrollSteps, pointerDistance);

  @override
  String toString() =>
      'InputCountsEntity(keyPresses: $keyPresses, mouseClicks: $mouseClicks, '
      'scrollSteps: $scrollSteps, pointerDistance: $pointerDistance)';
}
