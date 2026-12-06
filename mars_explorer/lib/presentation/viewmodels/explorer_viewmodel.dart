import 'package:flutter/foundation.dart';

import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/errors/rover_failure.dart';
import '../../domain/usecases/load_rover_region.dart';

enum ExplorerStatus { initial, loading, ready, empty, error }

/// Presentation state coordinator for exploring historical Mars rover regions.
class ExplorerViewModel extends ChangeNotifier {
  ExplorerViewModel(this._loadRegion);

  final LoadRoverRegion _loadRegion;

  ExplorerStatus _status = ExplorerStatus.initial;
  RoverId _selectedRover = RoverId.perseverance;
  RoverRegion? _region;
  RoverWaypoint? _selectedWaypoint;
  String? _errorMessage;
  RoverFailureKind? _failureKind;

  int _requestToken = 0;
  bool _disposed = false;

  ExplorerStatus get status => _status;
  RoverId get selectedRover => _selectedRover;
  RoverRegion? get region => _region;
  RoverWaypoint? get selectedWaypoint => _selectedWaypoint;
  String? get errorMessage => _errorMessage;
  RoverFailureKind? get failureKind => _failureKind;

  bool get isLoading => _status == ExplorerStatus.loading;
  bool get isEmpty => _status == ExplorerStatus.empty;
  bool get hasError => _status == ExplorerStatus.error;
  bool get isReady => _status == ExplorerStatus.ready;

  Future<void> load(RoverId rover) async {
    if (_disposed) return;
    final token = ++_requestToken;
    _selectedRover = rover;
    _selectedWaypoint = null;
    _region = null;
    _errorMessage = null;
    _failureKind = null;
    _status = ExplorerStatus.loading;
    _safeNotify();

    try {
      final loaded = await _loadRegion(rover);
      if (_disposed || token != _requestToken) return;
      _region = loaded;
      _status = loaded.traverses.isEmpty && loaded.waypoints.isEmpty
          ? ExplorerStatus.empty
          : ExplorerStatus.ready;
    } on RoverFailure catch (failure) {
      if (_disposed || token != _requestToken) return;
      _region = null;
      _selectedWaypoint = null;
      _failureKind = failure.kind;
      _errorMessage = failure.message;
      _status = ExplorerStatus.error;
    } catch (_) {
      if (_disposed || token != _requestToken) return;
      _region = null;
      _selectedWaypoint = null;
      _failureKind = RoverFailureKind.unavailable;
      _errorMessage = 'No se pudo abrir el mapa local. Reintenta.';
      _status = ExplorerStatus.error;
    }
    _safeNotify();
  }

  Future<void> selectRover(RoverId rover) async {
    if (rover == _selectedRover &&
        (_status == ExplorerStatus.ready ||
            _status == ExplorerStatus.loading)) {
      return;
    }
    await load(rover);
  }

  Future<void> retry() => load(_selectedRover);

  void selectWaypoint(RoverWaypoint? waypoint) {
    if (_disposed) return;
    if (waypoint != null && !(_region?.waypoints.contains(waypoint) ?? false)) {
      return;
    }
    if (_selectedWaypoint == waypoint) return;
    _selectedWaypoint = waypoint;
    _safeNotify();
  }

  void clearSelection() => selectWaypoint(null);

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
