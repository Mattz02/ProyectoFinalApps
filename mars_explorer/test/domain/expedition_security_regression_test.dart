import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/planning_region.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/repositories/expedition_repository.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:explorador_marte/domain/usecases/validate_expedition.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regressions for the M05/M06 security review findings L1 (label rule vs
/// SQLite CHECK) and L2 (unbounded source waypoint id). Synthetic fixtures.
final class _CapturingRepository implements ExpeditionRepository {
  ExpeditionDraft? created;

  @override
  Future<Expedition> create(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) async {
    created = draft;
    return Expedition(
      id: 1,
      name: draft.name,
      rover: draft.rover,
      points: draft.points,
      createdAtUtc: nowUtc,
      updatedAtUtc: nowUtc,
    );
  }

  @override
  Future<Expedition> update(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) => throw UnimplementedError();
  @override
  Future<void> delete(int id) => throw UnimplementedError();
  @override
  Future<Expedition> findById(int id) => throw UnimplementedError();
  @override
  Future<List<Expedition>> list() => throw UnimplementedError();
}

final _region = PlanningRegion(
  rover: RoverId.perseverance,
  bounds: GeoBounds(south: 18, north: 19, west: 77, east: 78),
);

ExpeditionPoint _point({String? label, String? source}) => ExpeditionPoint(
  coordinate: GeoCoordinate(latitude: 18.5, longitude: 77.5),
  label: label,
  sourceWaypointId: source,
);

void main() {
  test(
    'L1: a padded 80-code-point label is stored trimmed (fits the CHECK)',
    () async {
      final repo = _CapturingRepository();
      final label = 'x' * expeditionPointLabelMaxLength;
      await SaveExpedition(repo)(
        ExpeditionDraft(
          name: 'Ruta',
          rover: RoverId.perseverance,
          points: [
            _point(label: '   $label  '),
            _point(),
          ],
        ),
        _region,
      );
      final stored = repo.created!.points.first.label!;
      expect(stored, label);
      expect(stored.runes.length, expeditionPointLabelMaxLength);
    },
  );

  test('L1: a whitespace-only label is rejected before any write', () async {
    final repo = _CapturingRepository();
    await expectLater(
      SaveExpedition(repo)(
        ExpeditionDraft(
          name: 'Ruta',
          rover: RoverId.perseverance,
          points: [
            _point(label: '   '),
            _point(),
          ],
        ),
        _region,
      ),
      throwsA(
        isA<ExpeditionFailure>().having(
          (failure) => failure.issues,
          'issues',
          contains(
            const ExpeditionIssue(
              ExpeditionIssueKind.pointLabelInvalid,
              pointIndex: 0,
            ),
          ),
        ),
      ),
    );
    expect(repo.created, isNull);
  });

  test('L2: source waypoint ids are bounded to 1-64 code points', () {
    const validate = ValidateExpedition();
    List<ExpeditionIssue> issuesFor(String source) => validate(
      ExpeditionDraft(
        name: 'Ruta',
        rover: RoverId.perseverance,
        points: [
          _point(source: source),
          _point(),
        ],
      ),
      _region,
    );
    expect(issuesFor('a' * expeditionSourceWaypointIdMaxLength), isEmpty);
    expect(issuesFor('a' * (expeditionSourceWaypointIdMaxLength + 1)), [
      const ExpeditionIssue(
        ExpeditionIssueKind.pointSourceInvalid,
        pointIndex: 0,
      ),
    ]);
    expect(issuesFor(' '), [
      const ExpeditionIssue(
        ExpeditionIssueKind.pointSourceInvalid,
        pointIndex: 0,
      ),
    ]);
  });
}
