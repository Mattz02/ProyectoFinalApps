/// Mars latitude and east-positive longitude in degrees.
final class GeoCoordinate {
  GeoCoordinate({required this.latitude, required this.longitude}) {
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw ArgumentError.value(latitude, 'latitude', 'Must be in [-90, 90].');
    }
    if (!longitude.isFinite || longitude < -180 || longitude >= 180) {
      throw ArgumentError.value(
        longitude,
        'longitude',
        'Must be east-positive and in [-180, 180).',
      );
    }
  }

  final double latitude;
  final double longitude;
}
