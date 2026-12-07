import '../entities/expedition.dart';
import '../repositories/expedition_repository.dart';

/// Lists saved expeditions, most recently updated first.
final class ListExpeditions {
  const ListExpeditions(this._repository);

  final ExpeditionRepository _repository;

  Future<List<Expedition>> call() => _repository.list();
}
