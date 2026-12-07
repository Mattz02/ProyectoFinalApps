/// User-supplied simulation inputs, not measurements or safety thresholds.
final class MissionBudgetAssumptions {
  MissionBudgetAssumptions({
    required this.speedKmH,
    required this.maxTravelHours,
    required this.reservePercent,
  }) {
    if (!speedKmH.isFinite || speedKmH <= 0 || speedKmH > 100) {
      throw ArgumentError.value(speedKmH, 'speedKmH', 'Expected (0, 100].');
    }
    if (!maxTravelHours.isFinite ||
        maxTravelHours <= 0 ||
        maxTravelHours > 1000) {
      throw ArgumentError.value(
        maxTravelHours,
        'maxTravelHours',
        'Expected (0, 1000].',
      );
    }
    if (!reservePercent.isFinite ||
        reservePercent < 0 ||
        reservePercent >= 100) {
      throw ArgumentError.value(
        reservePercent,
        'reservePercent',
        'Expected [0, 100).',
      );
    }
  }

  final double speedKmH;
  final double maxTravelHours;
  final double reservePercent;
}

final class MissionEstimate {
  const MissionEstimate({
    required this.movingHours,
    required this.usableHours,
    required this.remainingHours,
  });

  final double movingHours;
  final double usableHours;
  final double remainingHours;

  /// Equality is within the model. This is not an operational safety claim.
  bool get withinBudget => remainingHours >= 0;
}
