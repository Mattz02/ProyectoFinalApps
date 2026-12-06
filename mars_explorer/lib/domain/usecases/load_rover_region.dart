import '../entities/rover.dart';
import '../entities/rover_region.dart';
import '../errors/rover_failure.dart';
import '../repositories/rover_repository.dart';

final class LoadRoverRegion {
  const LoadRoverRegion(this._repository);

  final RoverRepository _repository;

  Future<RoverRegion> call(RoverId rover) async {
    final region = await _repository.load(rover);
    if (region.rover != rover) {
      throw const RoverFailure(
        kind: RoverFailureKind.invalidData,
        message: 'The snapshot belongs to a different rover.',
      );
    }
    return region;
  }
}
