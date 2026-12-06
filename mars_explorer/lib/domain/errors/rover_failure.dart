enum RoverFailureKind { missingAsset, invalidData, unavailable }

final class RoverFailure implements Exception {
  const RoverFailure({required this.kind, required this.message});

  final RoverFailureKind kind;
  final String message;

  @override
  String toString() => 'RoverFailure(${kind.name}): $message';
}
