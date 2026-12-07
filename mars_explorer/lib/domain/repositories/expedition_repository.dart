import '../entities/expedition.dart';

/// Persistence port for user expeditions. Implementations must write
/// atomically, preserve point order and throw [ExpeditionFailure] (never raw
/// infrastructure exceptions).
abstract interface class ExpeditionRepository {
  /// All saved expeditions, most recently updated first.
  Future<List<Expedition>> list();

  /// Throws [ExpeditionFailure] with kind `notFound` if [id] does not exist.
  Future<Expedition> findById(int id);

  /// Inserts the expedition and its ordered points in one transaction, with
  /// `createdAtUtc == updatedAtUtc == nowUtc`. `draft.id` must be `null`.
  Future<Expedition> create(ExpeditionDraft draft, {required DateTime nowUtc});

  /// Replaces name and ordered points of `draft.id` in one transaction,
  /// preserving its identity and creation time; retained points keep their
  /// IDs. Throws `notFound` if the expedition does not exist.
  Future<Expedition> update(ExpeditionDraft draft, {required DateTime nowUtc});

  /// Deletes the expedition and, by cascade, its points.
  /// Throws `notFound` if [id] does not exist.
  Future<void> delete(int id);
}
