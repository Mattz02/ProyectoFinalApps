import '../../domain/entities/expedition.dart';
import '../../domain/entities/planning_region.dart';
import '../../domain/entities/rover.dart';
import '../../domain/errors/expedition_failure.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../../domain/usecases/validate_expedition.dart';
import '../datasources/expedition_sqlite_datasource.dart';
import '../models/expedition_model.dart';

/// SQLite-backed [ExpeditionRepository]. Translates infrastructure and
/// corrupt-row errors into [ExpeditionFailure]; results are returned only
/// after the transaction has committed.
class ExpeditionRepositoryImpl implements ExpeditionRepository {
  ExpeditionRepositoryImpl(this._source, {required this.loadPlanningRegion});

  final ExpeditionSqliteDataSource _source;

  /// Supplies bounds derived from the application's verified offline snapshot.
  final Future<PlanningRegion> Function(RoverId) loadPlanningRegion;

  @override
  Future<List<Expedition>> list() => _guard(() async {
    final records = await _source.fetchAll();
    return [for (final record in records) record.toEntity()];
  });

  @override
  Future<Expedition> findById(int id) => _guard(() async {
    final record = await _source.fetchById(id);
    if (record == null) throw _notFound(id);
    return record.toEntity();
  });

  @override
  Future<Expedition> create(ExpeditionDraft draft, {required DateTime nowUtc}) {
    if (draft.id != null) {
      throw ArgumentError.value(draft.id, 'draft.id', 'Must be null.');
    }
    return _guard(() async {
      final record = await _validatedRecord(draft, nowUtc);
      return (await _source.insert(record)).toEntity();
    });
  }

  @override
  Future<Expedition> update(ExpeditionDraft draft, {required DateTime nowUtc}) {
    final id = draft.id;
    if (id == null) {
      throw ArgumentError.value(draft.id, 'draft.id', 'Must not be null.');
    }
    return _guard(() async {
      final record = await _validatedRecord(draft, nowUtc);
      final saved = await _source.update(record);
      if (saved == null) throw _notFound(id);
      return saved.toEntity();
    });
  }

  @override
  Future<void> delete(int id) => _guard(() async {
    if (!await _source.delete(id)) throw _notFound(id);
  });

  Future<ExpeditionRecord> _validatedRecord(
    ExpeditionDraft draft,
    DateTime nowUtc,
  ) async {
    final region = await loadPlanningRegion(draft.rover);
    final issues = const ValidateExpedition()(draft, region);
    if (issues.isNotEmpty) {
      throw ExpeditionFailure(
        kind: ExpeditionFailureKind.validation,
        message: 'The expedition draft is invalid; nothing was written.',
        issues: issues,
      );
    }
    return ExpeditionRecord.fromDraft(
      draft.normalizedForSave(),
      nowUtcMs: nowUtc.millisecondsSinceEpoch,
    );
  }

  static ExpeditionFailure _notFound(int id) => ExpeditionFailure(
    kind: ExpeditionFailureKind.notFound,
    message: 'Expedition $id does not exist.',
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ExpeditionFailure {
      rethrow;
    } on RegionChangeRejected {
      throw const ExpeditionFailure(
        kind: ExpeditionFailureKind.validation,
        message: 'A saved expedition cannot move to another region.',
        issues: [ExpeditionIssue(ExpeditionIssueKind.regionMismatch)],
      );
    } catch (error) {
      // DatabaseException, corrupt rows (FormatException/ArgumentError/
      // TypeError) and open failures: nothing partial was committed.
      throw ExpeditionFailure(
        kind: ExpeditionFailureKind.storage,
        message: 'Local storage failed: ${error.runtimeType}.',
      );
    }
  }
}
