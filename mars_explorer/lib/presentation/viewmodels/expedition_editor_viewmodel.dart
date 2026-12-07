import 'package:flutter/foundation.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/entities/geo_coordinate.dart';
import '../../domain/entities/planning_region.dart';
import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/errors/expedition_failure.dart';
import '../../domain/errors/rover_failure.dart';
import '../../domain/usecases/calculate_route_distance.dart';
import '../../domain/usecases/load_rover_region.dart';
import '../../domain/usecases/save_expedition.dart';
import '../../domain/usecases/validate_expedition.dart';

enum EditorStatus { loading, ready, error }

/// Result of a request to add a point.
enum AddPointResult { added, outsideRegion, limitReached, notReady }

/// Route-scoped MVVM state for creating or editing one expedition.
///
/// Route edits (add, remove, move) are undoable one step at a time; the name
/// is edited in a text field with its own platform undo. Distances are always
/// derived from the current points, never cached separately.
class ExpeditionEditorViewModel extends ChangeNotifier {
  ExpeditionEditorViewModel({
    required this._loadRegion,
    required SaveExpedition saveExpedition,
    CalculateRouteDistance calculateDistance = const CalculateRouteDistance(),
    this._validate = const ValidateExpedition(),
    Expedition? initial,
    RoverId initialRover = RoverId.perseverance,
  }) : _save = saveExpedition,
       _calculate = calculateDistance,
       _expeditionId = initial?.id,
       _createdAtUtc = initial?.createdAtUtc,
       _updatedAtUtc = initial?.updatedAtUtc,
       _rover = initial?.rover ?? initialRover,
       _name = initial?.name ?? '',
       _points = List.unmodifiable(initial?.points ?? const []),
       _planningMode = initial == null {
    _baseline = _Snapshot(_name.trim(), _points);
    _measurement = _calculate(_coordinates(_points));
  }

  /// Bound on remembered undo steps; older steps are discarded.
  static const int maxUndoSteps = 100;

  final LoadRoverRegion _loadRegion;
  final SaveExpedition _save;
  final CalculateRouteDistance _calculate;
  final ValidateExpedition _validate;

  EditorStatus _status = EditorStatus.loading;
  String? _loadError;
  RoverRegion? _region;
  PlanningRegion? _planningRegion;
  int _loadToken = 0;

  int? _expeditionId;
  DateTime? _createdAtUtc;
  DateTime? _updatedAtUtc;
  RoverId _rover;
  String _name;
  List<ExpeditionPoint> _points;
  late RouteMeasurement _measurement;
  final List<List<ExpeditionPoint>> _undo = [];
  late _Snapshot _baseline;

  bool _planningMode;
  bool _saving = false;
  bool _saveAttempted = false;
  List<ExpeditionIssue> _writeIssues = const [];
  String? _saveError;
  bool _disposed = false;

  EditorStatus get status => _status;
  String? get loadError => _loadError;
  RoverRegion? get region => _region;
  PlanningRegion? get planningRegion => _planningRegion;

  int? get expeditionId => _expeditionId;
  bool get isNew => _expeditionId == null;
  DateTime? get createdAtUtc => _createdAtUtc;
  DateTime? get updatedAtUtc => _updatedAtUtc;
  RoverId get rover => _rover;
  String get name => _name;
  List<ExpeditionPoint> get points => _points;
  List<GeoCoordinate> get coordinates => _coordinates(_points);
  RouteMeasurement get measurement => _measurement;

  bool get planningMode => _planningMode;
  bool get canUndo => !_saving && _undo.isNotEmpty;
  bool get isSaving => _saving;
  String? get saveError => _saveError;

  /// Region can only change while the route is empty, so points are never
  /// silently reinterpreted in another rover's area.
  bool get canChangeRover => _points.isEmpty && isNew;
  bool get isAtPointLimit => _points.length >= expeditionMaxPoints;

  bool get isDirty {
    final current = _Snapshot(_name.trim(), _points);
    return !current.sameAs(_baseline);
  }

  /// Issues for the current draft. Shown after the first save attempt so a
  /// brand-new form is not covered in errors.
  List<ExpeditionIssue> get issues {
    final region = _planningRegion;
    if (!_saveAttempted || region == null) return const [];
    return List.unmodifiable({..._validate(_draft(), region), ..._writeIssues});
  }

  Future<void> initialize() => _load(_rover);

  Future<void> retryLoad() => _load(_rover);

  Future<void> selectRover(RoverId rover) async {
    if (_saving || rover == _rover || !canChangeRover) return;
    _rover = rover;
    _undo.clear();
    _writeIssues = const [];
    await _load(rover);
  }

  Future<void> _load(RoverId rover) async {
    if (_disposed || _saving) return;
    final token = ++_loadToken;
    _status = EditorStatus.loading;
    _loadError = null;
    _region = null;
    _planningRegion = null;
    _notify();
    try {
      final region = await _loadRegion(rover);
      if (_disposed || token != _loadToken) return;
      _region = region;
      _planningRegion = PlanningRegion.fromSnapshot(region);
      _status = EditorStatus.ready;
    } on RoverFailure catch (failure) {
      if (_disposed || token != _loadToken) return;
      _loadError = failure.message;
      _status = EditorStatus.error;
    } catch (_) {
      if (_disposed || token != _loadToken) return;
      _loadError = 'No se pudo abrir el mapa local de la región.';
      _status = EditorStatus.error;
    }
    _notify();
  }

  void setPlanningMode(bool enabled) {
    if (_saving || _planningMode == enabled) return;
    _planningMode = enabled;
    _notify();
  }

  void setName(String value) {
    if (_saving || _name == value) return;
    _name = value;
    _saveError = null;
    _writeIssues = const [];
    _notify();
  }

  AddPointResult addPoint(
    GeoCoordinate coordinate, {
    String? sourceWaypointId,
    String? label,
  }) {
    final region = _planningRegion;
    if (_saving || region == null || _status != EditorStatus.ready) {
      return AddPointResult.notReady;
    }
    if (isAtPointLimit) return AddPointResult.limitReached;
    if (!region.contains(coordinate)) return AddPointResult.outsideRegion;
    _apply([
      ..._points,
      ExpeditionPoint(
        coordinate: coordinate,
        sourceWaypointId: sourceWaypointId,
        label: label,
      ),
    ]);
    return AddPointResult.added;
  }

  void removePoint(int index) {
    if (_saving || index < 0 || index >= _points.length) return;
    _apply([..._points]..removeAt(index));
  }

  /// Moves the point at [from] so it ends at position [to] (both indices in
  /// the current list, after removal semantics as in a list move).
  void movePoint(int from, int to) {
    if (_saving || from < 0 || from >= _points.length) return;
    final target = to.clamp(0, _points.length - 1);
    if (from == target) return;
    final next = [..._points];
    final moved = next.removeAt(from);
    next.insert(target, moved);
    _apply(next);
  }

  /// Reverses the route order (total distance is preserved by symmetry).
  void reverseRoute() {
    if (_saving || _points.length < 2) return;
    _apply(_points.reversed.toList());
  }

  bool undo() {
    if (!canUndo) return false;
    _points = List.unmodifiable(_undo.removeLast());
    _writeIssues = const [];
    _saveError = null;
    _recalculate();
    _notify();
    return true;
  }

  /// Validates and persists. Returns the saved expedition, or `null` when
  /// validation failed or storage failed (see [issues] / [saveError]). The
  /// draft is kept intact on failure so the user can retry.
  Future<Expedition?> save() async {
    final region = _planningRegion;
    if (_saving || region == null) return null;
    _saveAttempted = true;
    _saveError = null;
    _writeIssues = const [];
    final draft = _draft();
    if (_validate(draft, region).isNotEmpty) {
      _notify();
      return null;
    }
    _saving = true;
    _notify();
    try {
      final saved = await _save(draft, region);
      if (_disposed) return saved;
      _expeditionId = saved.id;
      _createdAtUtc = saved.createdAtUtc;
      _updatedAtUtc = saved.updatedAtUtc;
      _name = saved.name;
      _points = List.unmodifiable(saved.points);
      _baseline = _Snapshot(_name.trim(), _points);
      _saveAttempted = false;
      _recalculate();
      return saved;
    } on ExpeditionFailure catch (failure) {
      if (failure.kind == ExpeditionFailureKind.validation &&
          failure.issues.isNotEmpty) {
        _writeIssues = List.unmodifiable(failure.issues);
      } else {
        _saveError = failure.kind == ExpeditionFailureKind.notFound
            ? 'La expedición ya no existe en este dispositivo. '
                  'Vuelve a la lista para actualizarla.'
            : 'No se pudo guardar en el almacenamiento local. '
                  'Tus cambios siguen aquí; reintenta.';
      }
      return null;
    } catch (_) {
      _saveError =
          'No se pudo guardar en el almacenamiento local. '
          'Tus cambios siguen aquí; reintenta.';
      return null;
    } finally {
      _saving = false;
      _notify();
    }
  }

  ExpeditionDraft _draft() => ExpeditionDraft(
    id: _expeditionId,
    name: _name,
    rover: _rover,
    points: _points,
  );

  void _apply(List<ExpeditionPoint> next) {
    _undo.add(_points);
    if (_undo.length > maxUndoSteps) _undo.removeAt(0);
    _points = List.unmodifiable(next);
    _saveError = null;
    _writeIssues = const [];
    _recalculate();
    _notify();
  }

  void _recalculate() {
    _measurement = _calculate(_coordinates(_points));
  }

  static List<GeoCoordinate> _coordinates(List<ExpeditionPoint> points) =>
      List.unmodifiable(points.map((point) => point.coordinate));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Comparable content of the editable expedition, for unsaved-change checks.
final class _Snapshot {
  _Snapshot(this.name, List<ExpeditionPoint> points)
    : points = List.unmodifiable(points);

  final String name;
  final List<ExpeditionPoint> points;

  bool sameAs(_Snapshot other) {
    if (name != other.name || points.length != other.points.length) {
      return false;
    }
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = other.points[i];
      if (a.coordinate.latitude != b.coordinate.latitude ||
          a.coordinate.longitude != b.coordinate.longitude ||
          a.sourceWaypointId != b.sourceWaypointId ||
          a.label != b.label) {
        return false;
      }
    }
    return true;
  }
}
