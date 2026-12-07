import 'package:explorador_marte/domain/entities/mission_budget.dart';
import 'package:explorador_marte/domain/usecases/calculate_mission_budget.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculate = CalculateMissionBudget();

  test('decimal equality remains within the model; a real excess does not', () {
    final inputs = MissionBudgetAssumptions(
      speedKmH: 1,
      maxTravelHours: 0.3,
      reservePercent: 80,
    );
    final exact = calculate(0.06, inputs);
    expect(exact.remainingHours, 0);
    expect(exact.withinBudget, isTrue);
    final excess = calculate(0.060000000001, inputs);
    expect(excess.remainingHours, isNegative);
    expect(excess.withinBudget, isFalse);
  });

  test('finite inputs that overflow moving duration are rejected', () {
    final inputs = MissionBudgetAssumptions(
      speedKmH: double.minPositive,
      maxTravelHours: 10,
      reservePercent: 25,
    );
    expect(() => calculate(5, inputs), throwsArgumentError);
  });
}
