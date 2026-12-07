import '../entities/expedition.dart';
import '../entities/planning_region.dart';
import '../errors/expedition_failure.dart';

/// Checks every save rule and returns all issues found (empty when valid):
/// trimmed name of 1–80 code points without control characters, 2–200
/// points, every point inside [region], and [region] matching the rover.
final class ValidateExpedition {
  const ValidateExpedition();

  List<ExpeditionIssue> call(ExpeditionDraft draft, PlanningRegion region) {
    final issues = <ExpeditionIssue>[];
    final name = draft.name.trim();
    if (name.isEmpty) {
      issues.add(const ExpeditionIssue(ExpeditionIssueKind.nameEmpty));
    } else if (name.runes.length > expeditionNameMaxLength) {
      issues.add(const ExpeditionIssue(ExpeditionIssueKind.nameTooLong));
    }
    if (name.runes.any(_isControl)) {
      issues.add(
        const ExpeditionIssue(ExpeditionIssueKind.nameHasControlCharacters),
      );
    }

    final count = draft.points.length;
    if (count < expeditionMinPoints) {
      issues.add(const ExpeditionIssue(ExpeditionIssueKind.tooFewPoints));
    } else if (count > expeditionMaxPoints) {
      issues.add(const ExpeditionIssue(ExpeditionIssueKind.tooManyPoints));
    }

    if (region.rover != draft.rover) {
      issues.add(const ExpeditionIssue(ExpeditionIssueKind.regionMismatch));
    } else {
      for (var i = 0; i < count; i++) {
        final label = draft.points[i].label;
        if (label != null &&
            (label.trim().isEmpty ||
                label.trim().runes.length > expeditionPointLabelMaxLength ||
                label.runes.any(_isControl))) {
          issues.add(
            ExpeditionIssue(
              ExpeditionIssueKind.pointLabelInvalid,
              pointIndex: i,
            ),
          );
        }
        final source = draft.points[i].sourceWaypointId;
        if (source != null &&
            (source.trim().isEmpty ||
                source.runes.length > expeditionSourceWaypointIdMaxLength ||
                source.runes.any(_isControl))) {
          issues.add(
            ExpeditionIssue(
              ExpeditionIssueKind.pointSourceInvalid,
              pointIndex: i,
            ),
          );
        }
        if (!region.contains(draft.points[i].coordinate)) {
          issues.add(
            ExpeditionIssue(
              ExpeditionIssueKind.pointOutsideRegion,
              pointIndex: i,
            ),
          );
        }
      }
    }
    return List.unmodifiable(issues);
  }

  /// C0 controls, DEL and C1 controls.
  static bool _isControl(int rune) =>
      rune < 0x20 || (rune >= 0x7F && rune <= 0x9F);
}
