import '../entities/expedition.dart';
import '../entities/planning_region.dart';
import '../errors/expedition_failure.dart';
import '../repositories/expedition_repository.dart';
import 'validate_expedition.dart';

/// Validates and persists an expedition draft: creates it when `draft.id` is
/// `null`, otherwise updates the stored expedition. The name is stored
/// trimmed and timestamps are UTC from the injected clock. Throws
/// [ExpeditionFailure] of kind `validation` without writing anything when
/// the draft is invalid.
final class SaveExpedition {
  SaveExpedition(
    this._repository, {
    DateTime Function()? clock,
    this._validate = const ValidateExpedition(),
  }) : _clock = clock ?? DateTime.now;

  final ExpeditionRepository _repository;
  final DateTime Function() _clock;
  final ValidateExpedition _validate;

  Future<Expedition> call(ExpeditionDraft draft, PlanningRegion region) async {
    final issues = _validate(draft, region);
    if (issues.isNotEmpty) {
      throw ExpeditionFailure(
        kind: ExpeditionFailureKind.validation,
        message: 'The expedition draft is invalid; nothing was written.',
        issues: issues,
      );
    }
    final normalized = ExpeditionDraft(
      id: draft.id,
      name: draft.name.trim(),
      rover: draft.rover,
      // Labels are stored trimmed (blank → none) so the domain rule and the
      // SQLite CHECK on the stored value always agree.
      points: [
        for (final point in draft.points)
          ExpeditionPoint(
            id: point.id,
            coordinate: point.coordinate,
            label: (point.label?.trim().isEmpty ?? true)
                ? null
                : point.label!.trim(),
            sourceWaypointId: point.sourceWaypointId,
          ),
      ],
    );
    // Storage keeps UTC epoch milliseconds; truncate here so the returned
    // entity equals what a later read (or reopened database) yields.
    final nowUtc = DateTime.fromMillisecondsSinceEpoch(
      _clock().millisecondsSinceEpoch,
      isUtc: true,
    );
    return normalized.id == null
        ? _repository.create(normalized, nowUtc: nowUtc)
        : _repository.update(normalized, nowUtc: nowUtc);
  }
}
