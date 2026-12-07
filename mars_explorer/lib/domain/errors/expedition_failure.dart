enum ExpeditionIssueKind {
  /// The name is empty after trimming whitespace.
  nameEmpty,

  /// The trimmed name exceeds [expeditionNameMaxLength] code points.
  nameTooLong,

  /// The name contains control characters (e.g. line breaks or tabs).
  nameHasControlCharacters,

  /// Fewer than [expeditionMinPoints] points.
  tooFewPoints,

  /// More than [expeditionMaxPoints] points.
  tooManyPoints,

  /// A point lies outside the planning region; see [ExpeditionIssue.pointIndex].
  pointOutsideRegion,

  /// The planning region belongs to a different rover than the expedition,
  /// or an update tried to move a saved expedition to another rover.
  regionMismatch,

  /// A point label is blank, too long or contains control characters;
  /// see [ExpeditionIssue.pointIndex].
  pointLabelInvalid,

  /// A referenced historical waypoint ID is blank or longer than
  /// [expeditionSourceWaypointIdMaxLength]; see [ExpeditionIssue.pointIndex].
  pointSourceInvalid,
}

/// A single validation problem. [pointIndex] is the zero-based route position
/// for point-specific issues and `null` otherwise.
final class ExpeditionIssue {
  const ExpeditionIssue(this.kind, {this.pointIndex});

  final ExpeditionIssueKind kind;
  final int? pointIndex;

  @override
  bool operator ==(Object other) =>
      other is ExpeditionIssue &&
      other.kind == kind &&
      other.pointIndex == pointIndex;

  @override
  int get hashCode => Object.hash(kind, pointIndex);

  @override
  String toString() =>
      'ExpeditionIssue(${kind.name}${pointIndex == null ? '' : ', $pointIndex'})';
}

enum ExpeditionFailureKind { validation, notFound, storage }

/// Typed domain failure for expedition operations. Infrastructure errors are
/// translated to [ExpeditionFailureKind.storage]; nothing was written when a
/// validation failure is thrown.
final class ExpeditionFailure implements Exception {
  const ExpeditionFailure({
    required this.kind,
    required this.message,
    this.issues = const <ExpeditionIssue>[],
  });

  final ExpeditionFailureKind kind;
  final String message;
  final List<ExpeditionIssue> issues;

  @override
  String toString() => 'ExpeditionFailure(${kind.name}): $message';
}
