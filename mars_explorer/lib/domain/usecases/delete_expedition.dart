import '../repositories/expedition_repository.dart';

/// Deletes a saved expedition and its points. Callers must obtain the user's
/// confirmation before invoking it.
final class DeleteExpedition {
  const DeleteExpedition(this._repository);

  final ExpeditionRepository _repository;

  Future<void> call(int id) => _repository.delete(id);
}
