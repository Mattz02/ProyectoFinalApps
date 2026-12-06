import '../entities/rover.dart';
import '../entities/rover_region.dart';

abstract interface class RoverRepository {
  /// Loads the requested rover's snapshot or throws a domain rover failure.
  Future<RoverRegion> load(RoverId rover);
}
