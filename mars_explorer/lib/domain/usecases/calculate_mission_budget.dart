import 'dart:math' as math;

import '../entities/mission_budget.dart';

final class CalculateMissionBudget {
  const CalculateMissionBudget();

  MissionEstimate call(
    double distanceKm,
    MissionBudgetAssumptions assumptions,
  ) {
    if (!distanceKm.isFinite || distanceKm < 0) {
      throw ArgumentError.value(distanceKm, 'distanceKm', 'Invalid distance.');
    }
    final movingHours = distanceKm / assumptions.speedKmH;
    if (!movingHours.isFinite) {
      throw ArgumentError('The modeled duration is not finite.');
    }
    final usableFraction = (100 - assumptions.reservePercent) / 100;
    final usableHours = assumptions.maxTravelHours * usableFraction;
    final difference = usableHours - movingHours;
    // Only absorb binary roundoff at the scale of the time values, not
    // differences at the precision used for display.
    final roundingTolerance =
        math.max(usableHours, movingHours) * (4 * 2.220446049250313e-16);
    return MissionEstimate(
      movingHours: movingHours,
      usableHours: usableHours,
      remainingHours: difference.abs() <= roundingTolerance ? 0 : difference,
    );
  }
}
