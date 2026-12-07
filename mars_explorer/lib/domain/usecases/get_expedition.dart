import '../entities/expedition.dart';
import '../repositories/expedition_repository.dart';

/// Opens one saved expedition by its stable identity.
final class GetExpedition {
  const GetExpedition(this._repository);

  final ExpeditionRepository _repository;

  Future<Expedition> call(int id) => _repository.findById(id);
}
