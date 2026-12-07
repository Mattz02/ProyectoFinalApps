import 'package:flutter/foundation.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/errors/expedition_failure.dart';
import '../../domain/usecases/calculate_route_distance.dart';
import '../../domain/usecases/delete_expedition.dart';
import '../../domain/usecases/list_expeditions.dart';

enum ExpeditionsStatus { loading, ready, empty, error }

/// App-scoped list of saved expeditions. Refresh it after every successful
/// write so all screens show committed data immediately.
class ExpeditionsViewModel extends ChangeNotifier {
  ExpeditionsViewModel({
    required ListExpeditions listExpeditions,
    required DeleteExpedition deleteExpedition,
    CalculateRouteDistance calculateDistance = const CalculateRouteDistance(),
  }) : _list = listExpeditions,
       _delete = deleteExpedition,
       _calculate = calculateDistance;

  final ListExpeditions _list;
  final DeleteExpedition _delete;
  final CalculateRouteDistance _calculate;

  ExpeditionsStatus _status = ExpeditionsStatus.loading;
  List<Expedition> _expeditions = const [];
  final Map<int, double> _totals = {};
  String? _errorMessage;
  final Set<int> _deleting = {};
  int _token = 0;
  bool _disposed = false;

  ExpeditionsStatus get status => _status;
  List<Expedition> get expeditions => _expeditions;
  String? get errorMessage => _errorMessage;
  bool isDeleting(int id) => _deleting.contains(id);

  /// Modeled total distance derived from the stored coordinates.
  double totalKmOf(Expedition expedition) => _totals.putIfAbsent(
    expedition.id,
    () => _calculate(expedition.coordinates).totalKm,
  );

  /// Loads the list. While data is already visible, refreshing keeps it on
  /// screen instead of flashing a spinner.
  Future<void> load() async {
    if (_disposed) return;
    final token = ++_token;
    if (_expeditions.isEmpty || _status == ExpeditionsStatus.error) {
      _status = ExpeditionsStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      final loaded = await _list();
      if (_disposed || token != _token) return;
      _expeditions = List.unmodifiable(loaded);
      _totals.clear();
      _errorMessage = null;
      _status = loaded.isEmpty
          ? ExpeditionsStatus.empty
          : ExpeditionsStatus.ready;
    } catch (_) {
      if (_disposed || token != _token) return;
      _errorMessage =
          'No se pudieron leer las expediciones guardadas en este dispositivo.';
      _status = ExpeditionsStatus.error;
    }
    _notify();
  }

  Future<void> refresh() => load();

  /// Deletes after the caller obtained confirmation. Returns `null` on
  /// success or a Spanish error message; the list is reloaded either way.
  Future<String?> delete(int id) async {
    if (_deleting.contains(id)) return null;
    _deleting.add(id);
    _notify();
    String? error;
    try {
      await _delete(id);
    } on ExpeditionFailure catch (failure) {
      error = failure.kind == ExpeditionFailureKind.notFound
          ? 'La expedición ya había sido eliminada.'
          : 'No se pudo eliminar la expedición. Reintenta.';
    } catch (_) {
      error = 'No se pudo eliminar la expedición. Reintenta.';
    } finally {
      _deleting.remove(id);
    }
    await load();
    return error;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
