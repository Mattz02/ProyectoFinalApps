import '../entities/expedition.dart';
import '../entities/mission_budget.dart';
import 'calculate_mission_budget.dart';
import 'calculate_route_distance.dart';

final class ComparedRoute {
  const ComparedRoute({
    required this.pointCount,
    required this.distanceKm,
    required this.estimate,
  });

  final int pointCount;
  final double distanceKm;
  final MissionEstimate estimate;
}

final class ExpeditionComparison {
  const ExpeditionComparison(this.a, this.b);

  final ComparedRoute a;
  final ComparedRoute b;
  double get deltaDistanceKm => b.distanceKm - a.distanceKm;
  double get deltaMovingHours =>
      b.estimate.movingHours - a.estimate.movingHours;
}

final class CompareExpeditions {
  const CompareExpeditions({
    this.distance = const CalculateRouteDistance(),
    this.budget = const CalculateMissionBudget(),
  });

  final CalculateRouteDistance distance;
  final CalculateMissionBudget budget;

  ExpeditionComparison call(
    Expedition a,
    Expedition b,
    MissionBudgetAssumptions assumptions,
  ) {
    if (a.id == b.id) {
      throw ArgumentError('Choose two distinct saved expeditions.');
    }
    if (a.rover != b.rover) {
      throw ArgumentError('Choose expeditions from the same region.');
    }
    ComparedRoute measure(Expedition route) {
      final distanceKm = distance(route.coordinates).totalKm;
      return ComparedRoute(
        pointCount: route.points.length,
        distanceKm: distanceKm,
        estimate: budget(distanceKm, assumptions),
      );
    }

    return ExpeditionComparison(measure(a), measure(b));
  }
}
