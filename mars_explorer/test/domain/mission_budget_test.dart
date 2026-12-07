import 'package:explorador_marte/domain/entities/mission_budget.dart';
import 'package:explorador_marte/domain/usecases/calculate_mission_budget.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculate = CalculateMissionBudget();

  test('AC15 reserve reduces usable hours; equality is within the model', () {
    final assumptions = MissionBudgetAssumptions(
      speedKmH: 4,
      maxTravelHours: 10,
      reservePercent: 25,
    );
    final exact = calculate(30, assumptions);
    expect(exact.movingHours, 7.5);
    expect(exact.usableHours, 7.5);
    expect(exact.remainingHours, 0);
    expect(exact.withinBudget, isTrue);
    final exceeds = calculate(32, assumptions);
    expect(exceeds.remainingHours, -0.5);
    expect(exceeds.withinBudget, isFalse);
    final fits = calculate(24, assumptions);
    expect(fits.remainingHours, 1.5);
    expect(fits.withinBudget, isTrue);
  });

  test('AC15 validates finite inputs and all specified endpoints', () {
    for (final (speed, hours, reserve) in <(double, double, double)>[
      (0, 2, 0),
      (-1, 2, 0),
      (100.001, 2, 0),
      (double.nan, 2, 0),
      (1, 0, 0),
      (1, 1000.001, 0),
      (1, double.infinity, 0),
      (1, 2, -0.001),
      (1, 2, 100),
      (1, 2, double.nan),
    ]) {
      expect(
        () => MissionBudgetAssumptions(
          speedKmH: speed,
          maxTravelHours: hours,
          reservePercent: reserve,
        ),
        throwsArgumentError,
      );
    }
    final max = MissionBudgetAssumptions(
      speedKmH: 100,
      maxTravelHours: 1000,
      reservePercent: 0,
    );
    expect(calculate(0, max).remainingHours, 1000);
    expect(() => calculate(double.infinity, max), throwsArgumentError);
    expect(() => calculate(-1, max), throwsArgumentError);
  });
}
