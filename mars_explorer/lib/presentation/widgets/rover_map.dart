import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/geo_coordinate.dart';
import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/services/geometry/mars_geometry.dart';
import '../theme/explorer_theme.dart';

/// Scale bar readout derived from uniform region fit and current zoom.
final class RoverScaleBar {
  const RoverScaleBar({
    required this.kilometers,
    required this.widthPx,
    required this.label,
  });

  final double kilometers;
  final double widthPx;
  final String label;
}

/// Pure uniform-scale local projection adapter between Mars geographic
/// coordinates and base scene pixel coordinates.
final class RoverMapViewportMath {
  const RoverMapViewportMath._({
    required this.projection,
    required this.viewportSize,
    required this.midXKm,
    required this.midYKm,
    required this.pixelsPerKm,
  });

  factory RoverMapViewportMath.fit({
    required RoverRegion region,
    required Size viewportSize,
    double padding = 28.0,
  }) {
    final projected = _RegionProjectionCache.build(region);
    return RoverMapViewportMath.fromProjection(
      origin: projected.origin,
      projection: projected.projection,
      minXKm: projected.minXKm,
      maxXKm: projected.maxXKm,
      minYKm: projected.minYKm,
      maxYKm: projected.maxYKm,
      viewportSize: viewportSize,
      padding: padding,
    );
  }

  factory RoverMapViewportMath.fromProjection({
    required GeoCoordinate origin,
    required LocalMarsProjection projection,
    required double minXKm,
    required double maxXKm,
    required double minYKm,
    required double maxYKm,
    required Size viewportSize,
    double padding = 28.0,
  }) {
    final safeW = math.max(1.0, viewportSize.width);
    final safeH = math.max(1.0, viewportSize.height);
    final effectivePad = math.min(padding, math.min(safeW, safeH) * 0.14);
    final availW = math.max(1.0, safeW - 2 * effectivePad);
    final availH = math.max(1.0, safeH - 2 * effectivePad);

    final spanX = math.max(0.0, maxXKm - minXKm);
    final spanY = math.max(0.0, maxYKm - minYKm);
    final double pixelsPerKm;
    if (spanX <= 0 && spanY <= 0) {
      pixelsPerKm = math.min(availW, availH);
    } else if (spanX <= 0) {
      pixelsPerKm = availH / spanY;
    } else if (spanY <= 0) {
      pixelsPerKm = availW / spanX;
    } else {
      pixelsPerKm = math.min(availW / spanX, availH / spanY);
    }

    return RoverMapViewportMath._(
      projection: projection,
      viewportSize: Size(safeW, safeH),
      midXKm: (minXKm + maxXKm) / 2,
      midYKm: (minYKm + maxYKm) / 2,
      pixelsPerKm: pixelsPerKm,
    );
  }

  final LocalMarsProjection projection;
  final Size viewportSize;
  final double midXKm;
  final double midYKm;
  final double pixelsPerKm;

  Offset kmToScene(double xKm, double yKm) {
    final dx = viewportSize.width / 2 + (xKm - midXKm) * pixelsPerKm;
    final dy = viewportSize.height / 2 - (yKm - midYKm) * pixelsPerKm;
    return Offset(dx, dy);
  }

  ({double x, double y}) sceneToKm(Offset scenePoint) {
    final xKm = midXKm + (scenePoint.dx - viewportSize.width / 2) / pixelsPerKm;
    final yKm =
        midYKm - (scenePoint.dy - viewportSize.height / 2) / pixelsPerKm;
    return (x: xKm, y: yKm);
  }

  Offset geoToScene(GeoCoordinate coordinate) {
    final km = projection.project(coordinate);
    return kmToScene(km.x, km.y);
  }

  GeoCoordinate sceneToGeo(Offset scenePoint) {
    final km = sceneToKm(scenePoint);
    return projection.unproject(km.x, km.y);
  }

  Offset geoToScreen(GeoCoordinate coordinate, Matrix4 transform) {
    return MatrixUtils.transformPoint(transform, geoToScene(coordinate));
  }

  GeoCoordinate screenToGeo(
    Offset screenPoint,
    TransformationController controller,
  ) {
    return sceneToGeo(controller.toScene(screenPoint));
  }

  RoverScaleBar approximateScaleBar(double zoom) {
    const candidatesKm = <double>[
      0.005,
      0.01,
      0.02,
      0.05,
      0.1,
      0.2,
      0.5,
      1.0,
      2.0,
      5.0,
      10.0,
      20.0,
      50.0,
      100.0,
      200.0,
      500.0,
      1000.0,
      2000.0,
    ];
    final safeZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
    final screenPxPerKm = pixelsPerKm * safeZoom;
    const targetWidthPx = 68.0;

    var chosenKm = candidatesKm.first;
    var bestDiff = double.infinity;
    for (final candidate in candidatesKm) {
      final width = candidate * screenPxPerKm;
      final diff = (width - targetWidthPx).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        chosenKm = candidate;
      }
    }

    final widthPx = (chosenKm * screenPxPerKm).clamp(24.0, 128.0);
    final String label;
    if (chosenKm < 1.0) {
      label = '~${(chosenKm * 1000).round()} m (aprox.)';
    } else if (chosenKm >= 10.0 || chosenKm == chosenKm.roundToDouble()) {
      label = '~${chosenKm.round()} km (aprox.)';
    } else {
      label = '~${chosenKm.toStringAsFixed(1)} km (aprox.)';
    }
    return RoverScaleBar(kilometers: chosenKm, widthPx: widthPx, label: label);
  }
}

/// Called in planning mode with the tapped coordinate. When the tap hit a
/// historical waypoint, [snappedWaypoint] is that waypoint and [coordinate]
/// is its exact source coordinate.
typedef PlanningTapCallback = void Function(
  GeoCoordinate coordinate,
  RoverWaypoint? snappedWaypoint,
);

/// Interactive schematic Mars rover map with cached geometry and inverse tap
/// projection via [TransformationController.toScene].
class RoverMap extends StatefulWidget {
  const RoverMap({
    super.key,
    required this.region,
    this.selectedWaypoint,
    required this.onWaypointSelected,
    this.onCoordinateTapped,
    this.onShowCoincidentInList,
    this.controller,
    this.plannedRoute = const <GeoCoordinate>[],
    this.planningMode = false,
    this.onPlanningTap,
  });

  final RoverRegion region;
  final RoverWaypoint? selectedWaypoint;
  final ValueChanged<RoverWaypoint> onWaypointSelected;
  final ValueChanged<GeoCoordinate>? onCoordinateTapped;
  final VoidCallback? onShowCoincidentInList;
  final TransformationController? controller;

  /// Hypothetical expedition route drawn above the historical layers as a
  /// dashed line with numbered markers. Empty by default.
  final List<GeoCoordinate> plannedRoute;

  /// When true and [onPlanningTap] is set, a tap (never a drag or pinch,
  /// which the gesture arena assigns to the [InteractiveViewer]) proposes a
  /// new expedition point instead of selecting a waypoint.
  final bool planningMode;
  final PlanningTapCallback? onPlanningTap;

  @override
  State<RoverMap> createState() => RoverMapState();
}

class RoverMapState extends State<RoverMap> {
  static const double _hitRadiusScreenPx = 24.0;
  static const double _coincidentClusterPx = 6.0;

  late TransformationController _controller;
  late bool _ownsController;
  late _RegionProjectionCache _regionCache;
  _SceneGeometryCache? _sceneCache;

  double _paintZoomBucket = 1.0;
  bool _suppressTransformListener = false;
  GeoCoordinate? _lastTappedCoordinate;
  List<RoverWaypoint> _coincidentCandidates = const <RoverWaypoint>[];

  RoverMapViewportMath? get viewportMath => _sceneCache?.math;
  GeoCoordinate? get lastTappedCoordinate => _lastTappedCoordinate;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TransformationController();
    _controller.addListener(_handleTransformChanged);
    _regionCache = _RegionProjectionCache.build(widget.region);
  }

  @override
  void didUpdateWidget(covariant RoverMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_handleTransformChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? TransformationController();
      _controller.addListener(_handleTransformChanged);
    }

    if (!identical(oldWidget.region, widget.region)) {
      _regionCache = _RegionProjectionCache.build(widget.region);
      _sceneCache = null;
      _paintZoomBucket = 1.0;
      _lastTappedCoordinate = null;
      _coincidentCandidates = const <RoverWaypoint>[];
      _suppressTransformListener = true;
      try {
        _controller.value = Matrix4.identity();
      } finally {
        _suppressTransformListener = false;
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTransformChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleTransformChanged() {
    if (_suppressTransformListener || !mounted) return;
    final currentZoom = _currentZoom();
    if (currentZoom > _paintZoomBucket * 1.4 ||
        currentZoom < _paintZoomBucket / 1.4) {
      setState(() {
        _paintZoomBucket = currentZoom;
      });
    }
  }

  double _currentZoom() {
    final scale = _controller.value.getMaxScaleOnAxis();
    return scale.isFinite && scale > 0 ? scale : 1.0;
  }

  void resetView() {
    setState(() {
      _paintZoomBucket = 1.0;
      _controller.value = Matrix4.identity();
    });
  }

  void _handleTapUp(TapUpDetails details, _SceneGeometryCache sceneCache) {
    final localTap = details.localPosition;
    final scenePoint = _controller.toScene(localTap);

    GeoCoordinate? tappedCoord;
    try {
      tappedCoord = sceneCache.math.sceneToGeo(scenePoint);
    } on ArgumentError {
      tappedCoord = null;
    }

    final matrix = _controller.value;
    final hits =
        <({RoverWaypoint waypoint, Offset position, double distancePx})>[];
    for (final entry in sceneCache.waypoints) {
      final screenPos = MatrixUtils.transformPoint(matrix, entry.sceneOffset);
      final distance = (screenPos - localTap).distance;
      if (distance <= _hitRadiusScreenPx) {
        hits.add((
          waypoint: entry.waypoint,
          position: screenPos,
          distancePx: distance,
        ));
      }
    }

    final planningTap = widget.planningMode ? widget.onPlanningTap : null;
    if (planningTap != null) {
      hits.sort((a, b) => a.distancePx.compareTo(b.distancePx));
      final snapped = hits.isEmpty ? null : hits.first.waypoint;
      final coordinate = snapped?.coordinate ?? tappedCoord;
      if (coordinate == null) return;
      setState(() {
        _lastTappedCoordinate = null;
        _coincidentCandidates = const <RoverWaypoint>[];
      });
      planningTap(coordinate, snapped);
      return;
    }

    if (hits.isNotEmpty) {
      hits.sort((a, b) => a.distancePx.compareTo(b.distancePx));
      final closest = hits.first;
      final cluster = hits
          .where(
            (hit) =>
                (hit.position - closest.position).distance <=
                _coincidentClusterPx,
          )
          .map((hit) => hit.waypoint)
          .toList(growable: false);

      setState(() {
        _lastTappedCoordinate = tappedCoord;
        _coincidentCandidates = cluster.length > 1
            ? cluster
            : const <RoverWaypoint>[];
      });
      if (tappedCoord != null) {
        widget.onCoordinateTapped?.call(tappedCoord);
      }
      widget.onWaypointSelected(closest.waypoint);
      return;
    }

    setState(() {
      _lastTappedCoordinate = tappedCoord;
      _coincidentCandidates = const <RoverWaypoint>[];
    });
    if (tappedCoord != null) {
      widget.onCoordinateTapped?.call(tappedCoord);
    }
  }

  _SceneGeometryCache _ensureSceneCache(Size size) {
    final existing = _sceneCache;
    if (existing != null &&
        existing.viewportSize == size &&
        identical(existing.regionCache, _regionCache)) {
      return existing;
    }
    final rebuilt = _SceneGeometryCache.build(_regionCache, size);
    _sceneCache = rebuilt;
    return rebuilt;
  }

  @override
  Widget build(BuildContext context) {
    final regionTitle = widget.region.rover == RoverId.perseverance
        ? 'Cráter Jezero'
        : 'Cráter Gale–Mount Sharp';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(
                  math.max(1.0, constraints.maxWidth),
                  math.max(1.0, constraints.maxHeight),
                );
                final sceneCache = _ensureSceneCache(size);
                final margin = math.max(size.width, size.height) * 0.6;

                final planning =
                    widget.planningMode && widget.onPlanningTap != null;
                return Semantics(
                  label: planning
                      ? 'Mapa de planificación de ${widget.region.rover.name}, $regionTitle, '
                            'con ${widget.plannedRoute.length} puntos de expedición. '
                            'Toca para añadir un punto; arrastra o pellizca para mover el mapa sin añadir puntos.'
                      : 'Mapa esquemático de ${widget.region.rover.name}, $regionTitle. '
                            'Arrastra para desplazar, pellizca o usa la rueda para ampliar y toca un punto para ver detalles.',
                  child: Container(
                    color: ExplorerTheme.background,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _MarsGridPainter(
                                mathModel: sceneCache.math,
                                transformListenable: _controller,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTapUp: (details) =>
                                _handleTapUp(details, sceneCache),
                            child: InteractiveViewer(
                              transformationController: _controller,
                              minScale: 0.8,
                              maxScale: 40.0,
                              boundaryMargin: EdgeInsets.all(margin),
                              clipBehavior: Clip.hardEdge,
                              child: SizedBox.fromSize(
                                size: size,
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _TraversePainter(
                                      traversePath: sceneCache.traversePath,
                                      paintZoom: _paintZoomBucket,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _WaypointsOverlayPainter(
                                sceneCache: sceneCache,
                                selectedWaypointId: widget.selectedWaypoint?.id,
                                tappedCoordinate: _lastTappedCoordinate,
                                transformListenable: _controller,
                              ),
                            ),
                          ),
                        ),
                        if (widget.plannedRoute.isNotEmpty)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                key: const ValueKey('planned-route-overlay'),
                                painter: _PlannedRoutePainter(
                                  mathModel: sceneCache.math,
                                  route: widget.plannedRoute,
                                  transformListenable: _controller,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 4,
                          left: 8,
                          right: 4,
                          child: Row(
                            children: [
                              Expanded(
                                child: IgnorePointer(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: _HudPill(
                                      child: Text(
                                        'Retícula esquemática · $regionTitle',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: ExplorerTheme.textPrimary,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const IgnorePointer(child: _NorthBadge()),
                              const SizedBox(width: 4),
                              Material(
                                color: ExplorerTheme.surface.withValues(
                                  alpha: 0.9,
                                ),
                                shape: const CircleBorder(
                                  side: BorderSide(
                                    color: ExplorerTheme.borderSubtle,
                                  ),
                                ),
                                child: IconButton(
                                  key: const ValueKey('map-reset'),
                                  tooltip: 'Restablecer encuadre',
                                  onPressed: resetView,
                                  icon: const Icon(
                                    Icons.fit_screen_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 8,
                          bottom: 8,
                          child: IgnorePointer(
                            child: ListenableBuilder(
                              listenable: _controller,
                              builder: (context, _) {
                                final bar = sceneCache.math.approximateScaleBar(
                                  _currentZoom(),
                                );
                                return _ScaleBarHud(scaleBar: bar);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          _MapFooter(
            lastTappedCoordinate: _lastTappedCoordinate,
            coincidentCandidates: _coincidentCandidates,
            onSelectCandidate: widget.onWaypointSelected,
            onShowCoincidentInList: widget.onShowCoincidentInList,
            showPlannedRoute:
                widget.plannedRoute.isNotEmpty || widget.planningMode,
          ),
        ],
      ),
    );
  }
}

class _MapFooter extends StatelessWidget {
  const _MapFooter({
    required this.lastTappedCoordinate,
    required this.coincidentCandidates,
    required this.onSelectCandidate,
    required this.onShowCoincidentInList,
    this.showPlannedRoute = false,
  });

  final GeoCoordinate? lastTappedCoordinate;
  final List<RoverWaypoint> coincidentCandidates;
  final ValueChanged<RoverWaypoint> onSelectCandidate;
  final VoidCallback? onShowCoincidentInList;
  final bool showPlannedRoute;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        color: ExplorerTheme.surfaceLowest,
        border: Border(top: BorderSide(color: ExplorerTheme.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const _LegendItem(
                color: ExplorerTheme.primaryCopper,
                label: 'Recorrido histórico',
                isLine: true,
              ),
              const _LegendItem(
                color: ExplorerTheme.secondaryIceBlue,
                label: 'Puntos de paso',
              ),
              const _LegendItem(
                color: ExplorerTheme.textPrimary,
                label: 'Seleccionado',
                isRing: true,
              ),
              if (showPlannedRoute)
                const _LegendItem(
                  color: ExplorerTheme.plannedRoute,
                  label: 'Expedición planificada (hipotética)',
                  isLine: true,
                  isDashed: true,
                ),
              if (lastTappedCoordinate != null)
                Text(
                  'Toque: ${lastTappedCoordinate!.latitude.toStringAsFixed(4)}°, '
                  '${lastTappedCoordinate!.longitude.toStringAsFixed(4)}° E',
                  style: textTheme.labelSmall
                      ?.merge(ExplorerTheme.tabularStyle)
                      .copyWith(color: ExplorerTheme.secondaryIceBlue),
                ),
            ],
          ),
          if (coincidentCandidates.length > 1) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${coincidentCandidates.length} puntos coincidentes:',
                  style: textTheme.labelSmall?.copyWith(
                    color: ExplorerTheme.textMuted,
                  ),
                ),
                for (final candidate in coincidentCandidates.take(3))
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      candidate.sol != null
                          ? '${candidate.id} (Sol ${candidate.sol})'
                          : candidate.id,
                    ),
                    onPressed: () => onSelectCandidate(candidate),
                  ),
                if (onShowCoincidentInList != null)
                  TextButton(
                    onPressed: onShowCoincidentInList,
                    child: const Text('Ver en lista'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.isLine = false,
    this.isRing = false,
    this.isDashed = false,
  });

  final Color color;
  final String label;
  final bool isLine;
  final bool isRing;
  final bool isDashed;

  @override
  Widget build(BuildContext context) {
    final Widget symbol;
    if (isLine && isDashed) {
      symbol = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 4,
              height: 3,
              margin: const EdgeInsets.only(right: 1),
              color: color,
            ),
        ],
      );
    } else if (isLine) {
      symbol = Container(
        width: 14,
        height: 3,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    } else if (isRing) {
      symbol = Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      );
    } else {
      symbol = Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        symbol,
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: ExplorerTheme.textMuted),
          ),
        ),
      ],
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ExplorerTheme.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ExplorerTheme.borderSubtle),
      ),
      child: child,
    );
  }
}

class _NorthBadge extends StatelessWidget {
  const _NorthBadge();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Norte hacia arriba',
      child: _HudPill(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.north, size: 14, color: ExplorerTheme.textPrimary),
            const SizedBox(width: 2),
            Text(
              'N',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ExplorerTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaleBarHud extends StatelessWidget {
  const _ScaleBarHud({required this.scaleBar});

  final RoverScaleBar scaleBar;

  @override
  Widget build(BuildContext context) {
    return _HudPill(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            scaleBar.label,
            style: Theme.of(context).textTheme.labelSmall
                ?.merge(ExplorerTheme.tabularStyle)
                .copyWith(color: ExplorerTheme.textPrimary),
          ),
          const SizedBox(height: 3),
          Container(
            width: scaleBar.widthPx,
            height: 5,
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: ExplorerTheme.textPrimary, width: 1.5),
                right: BorderSide(color: ExplorerTheme.textPrimary, width: 1.5),
                bottom: BorderSide(
                  color: ExplorerTheme.textPrimary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _RegionProjectionCache {
  _RegionProjectionCache._({
    required this.origin,
    required this.projection,
    required this.projectedTraversesKm,
    required this.projectedWaypointsKm,
    required this.minXKm,
    required this.maxXKm,
    required this.minYKm,
    required this.maxYKm,
  });

  factory _RegionProjectionCache.build(RoverRegion region) {
    GeoCoordinate? reference;
    for (final line in region.traverses) {
      if (line.isNotEmpty) {
        reference = line.first;
        break;
      }
    }
    reference ??= region.waypoints.isNotEmpty
        ? region.waypoints.first.coordinate
        : GeoCoordinate(latitude: 0.0, longitude: 0.0);

    var minLat = reference.latitude;
    var maxLat = reference.latitude;
    var minDeltaLon = 0.0;
    var maxDeltaLon = 0.0;

    void includeBounds(GeoCoordinate c) {
      if (c.latitude < minLat) minLat = c.latitude;
      if (c.latitude > maxLat) maxLat = c.latitude;
      final dLon = _wrapLon(c.longitude - reference!.longitude);
      if (dLon < minDeltaLon) minDeltaLon = dLon;
      if (dLon > maxDeltaLon) maxDeltaLon = dLon;
    }

    for (final line in region.traverses) {
      for (final point in line) {
        includeBounds(point);
      }
    }
    for (final wp in region.waypoints) {
      includeBounds(wp.coordinate);
    }

    final origin = GeoCoordinate(
      latitude: ((minLat + maxLat) / 2).clamp(-89.9, 89.9).toDouble(),
      longitude: _wrapLon(
        reference.longitude + (minDeltaLon + maxDeltaLon) / 2,
      ),
    );
    final projection = LocalMarsProjection(origin);

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    void includeKm(double x, double y) {
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }

    final traversesKm = <List<Offset>>[];
    for (final line in region.traverses) {
      final projectedLine = <Offset>[];
      for (final coord in line) {
        final km = projection.project(coord);
        includeKm(km.x, km.y);
        projectedLine.add(Offset(km.x, km.y));
      }
      traversesKm.add(projectedLine);
    }

    final waypointsKm = <({RoverWaypoint waypoint, Offset kmOffset})>[];
    for (final wp in region.waypoints) {
      final km = projection.project(wp.coordinate);
      includeKm(km.x, km.y);
      waypointsKm.add((waypoint: wp, kmOffset: Offset(km.x, km.y)));
    }

    if (!minX.isFinite) {
      minX = -1.0;
      maxX = 1.0;
      minY = -1.0;
      maxY = 1.0;
    }

    return _RegionProjectionCache._(
      origin: origin,
      projection: projection,
      projectedTraversesKm: traversesKm,
      projectedWaypointsKm: waypointsKm,
      minXKm: minX,
      maxXKm: maxX,
      minYKm: minY,
      maxYKm: maxY,
    );
  }

  final GeoCoordinate origin;
  final LocalMarsProjection projection;
  final List<List<Offset>> projectedTraversesKm;
  final List<({RoverWaypoint waypoint, Offset kmOffset})> projectedWaypointsKm;
  final double minXKm;
  final double maxXKm;
  final double minYKm;
  final double maxYKm;

  static double _wrapLon(double degrees) {
    var d = degrees;
    while (d >= 180.0) {
      d -= 360.0;
    }
    while (d < -180.0) {
      d += 360.0;
    }
    return d;
  }
}

final class _SceneGeometryCache {
  _SceneGeometryCache._({
    required this.regionCache,
    required this.viewportSize,
    required this.math,
    required this.traversePath,
    required this.waypoints,
  });

  factory _SceneGeometryCache.build(
    _RegionProjectionCache regionCache,
    Size viewportSize,
  ) {
    final mathModel = RoverMapViewportMath.fromProjection(
      origin: regionCache.origin,
      projection: regionCache.projection,
      minXKm: regionCache.minXKm,
      maxXKm: regionCache.maxXKm,
      minYKm: regionCache.minYKm,
      maxYKm: regionCache.maxYKm,
      viewportSize: viewportSize,
    );

    final path = Path();
    for (final polyline in regionCache.projectedTraversesKm) {
      if (polyline.length < 2) continue;
      final first = mathModel.kmToScene(polyline.first.dx, polyline.first.dy);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < polyline.length; i++) {
        final pt = mathModel.kmToScene(polyline[i].dx, polyline[i].dy);
        path.lineTo(pt.dx, pt.dy);
      }
    }

    final waypoints = <({RoverWaypoint waypoint, Offset sceneOffset})>[
      for (final entry in regionCache.projectedWaypointsKm)
        (
          waypoint: entry.waypoint,
          sceneOffset: mathModel.kmToScene(
            entry.kmOffset.dx,
            entry.kmOffset.dy,
          ),
        ),
    ];

    return _SceneGeometryCache._(
      regionCache: regionCache,
      viewportSize: viewportSize,
      math: mathModel,
      traversePath: path,
      waypoints: waypoints,
    );
  }

  final _RegionProjectionCache regionCache;
  final Size viewportSize;
  final RoverMapViewportMath math;
  final Path traversePath;
  final List<({RoverWaypoint waypoint, Offset sceneOffset})> waypoints;
}

class _TraversePainter extends CustomPainter {
  const _TraversePainter({required this.traversePath, required this.paintZoom});

  final Path traversePath;
  final double paintZoom;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ExplorerTheme.primaryCopper
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.0 / paintZoom).clamp(0.03, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(traversePath, paint);
  }

  @override
  bool shouldRepaint(covariant _TraversePainter oldDelegate) {
    return !identical(oldDelegate.traversePath, traversePath) ||
        oldDelegate.paintZoom != paintZoom;
  }
}

class _WaypointsOverlayPainter extends CustomPainter {
  _WaypointsOverlayPainter({
    required this.sceneCache,
    required this.selectedWaypointId,
    required this.tappedCoordinate,
    required this.transformListenable,
  }) : super(repaint: transformListenable);

  final _SceneGeometryCache sceneCache;
  final String? selectedWaypointId;
  final GeoCoordinate? tappedCoordinate;
  final TransformationController transformListenable;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = transformListenable.value;
    final zoom = matrix.getMaxScaleOnAxis();
    // Keep the path readable at the region-wide view without removing
    // observations. The marker hit radius is independent of its paint radius.
    final radius = zoom < 2 ? 1.15 : (zoom < 5 ? 2.0 : 3.2);
    final dotFill = Paint()
      ..color = ExplorerTheme.secondaryIceBlue.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    final dotBorder = Paint()
      ..color = ExplorerTheme.background
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    Offset? selectedScreenPos;
    for (final entry in sceneCache.waypoints) {
      final pos = MatrixUtils.transformPoint(matrix, entry.sceneOffset);
      if (entry.waypoint.id == selectedWaypointId) {
        selectedScreenPos = pos;
        continue;
      }
      if (pos.dx < -12 ||
          pos.dx > size.width + 12 ||
          pos.dy < -12 ||
          pos.dy > size.height + 12) {
        continue;
      }
      canvas.drawCircle(pos, radius, dotFill);
      if (zoom >= 5) canvas.drawCircle(pos, radius, dotBorder);
    }

    if (selectedScreenPos != null) {
      final halo = Paint()
        ..color = ExplorerTheme.secondaryIceBlue.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill;
      final ring = Paint()
        ..color = ExplorerTheme.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      final core = Paint()
        ..color = ExplorerTheme.primaryCopper
        ..style = PaintingStyle.fill;
      canvas.drawCircle(selectedScreenPos, 13, halo);
      canvas.drawCircle(selectedScreenPos, 7, core);
      canvas.drawCircle(selectedScreenPos, 7, ring);
    }

    if (tappedCoordinate != null && selectedScreenPos == null) {
      final tapScreen = sceneCache.math.geoToScreen(tappedCoordinate!, matrix);
      if (tapScreen.dx >= -16 &&
          tapScreen.dx <= size.width + 16 &&
          tapScreen.dy >= -16 &&
          tapScreen.dy <= size.height + 16) {
        final crossPaint = Paint()
          ..color = ExplorerTheme.secondaryIceBlue.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawLine(
          Offset(tapScreen.dx - 7, tapScreen.dy),
          Offset(tapScreen.dx + 7, tapScreen.dy),
          crossPaint,
        );
        canvas.drawLine(
          Offset(tapScreen.dx, tapScreen.dy - 7),
          Offset(tapScreen.dx, tapScreen.dy + 7),
          crossPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaypointsOverlayPainter oldDelegate) {
    return !identical(oldDelegate.sceneCache, sceneCache) ||
        oldDelegate.selectedWaypointId != selectedWaypointId ||
        oldDelegate.tappedCoordinate?.latitude != tappedCoordinate?.latitude ||
        oldDelegate.tappedCoordinate?.longitude != tappedCoordinate?.longitude;
  }
}

/// Draws the hypothetical expedition as a dashed polyline with numbered
/// markers in screen space, so marker size and labels stay legible at any
/// zoom. Each straight on-screen segment is a display of the local
/// projection, not a modeled terrain path.
class _PlannedRoutePainter extends CustomPainter {
  _PlannedRoutePainter({
    required this.mathModel,
    required this.route,
    required this.transformListenable,
  }) : super(repaint: transformListenable);

  final RoverMapViewportMath mathModel;
  final List<GeoCoordinate> route;
  final TransformationController transformListenable;

  static const double _markerRadius = 10.0;
  static const double _dash = 7.0;
  static const double _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = transformListenable.value;
    final screen = <Offset>[
      for (final point in route) mathModel.geoToScreen(point, matrix),
    ];

    final casing = Paint()
      ..color = ExplorerTheme.background.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = ExplorerTheme.plannedRoute
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i + 1 < screen.length; i++) {
      _drawDashed(canvas, screen[i], screen[i + 1], casing);
      _drawDashed(canvas, screen[i], screen[i + 1], line);
    }

    final fill = Paint()..color = ExplorerTheme.plannedRoute;
    final ring = Paint()
      ..color = ExplorerTheme.background
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (var i = 0; i < screen.length; i++) {
      final center = screen[i];
      if (center.dx < -_markerRadius ||
          center.dy < -_markerRadius ||
          center.dx > size.width + _markerRadius ||
          center.dy > size.height + _markerRadius) {
        continue;
      }
      canvas.drawCircle(center, _markerRadius, fill);
      canvas.drawCircle(center, _markerRadius, ring);
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: ExplorerTheme.background,
            fontSize: i + 1 >= 100 ? 8.0 : 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
    }
  }

  void _drawDashed(Canvas canvas, Offset from, Offset to, Paint paint) {
    final delta = to - from;
    final length = delta.distance;
    if (!length.isFinite || length == 0) return;
    final direction = delta / length;
    // Bound work for extreme zoom levels; long dashes are still readable.
    final step = math.max(_dash + _gap, length / 400);
    final dash = step * _dash / (_dash + _gap);
    for (var start = 0.0; start < length; start += step) {
      final end = math.min(start + dash, length);
      canvas.drawLine(from + direction * start, from + direction * end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlannedRoutePainter oldDelegate) {
    return !identical(oldDelegate.mathModel, mathModel) ||
        !identical(oldDelegate.route, route);
  }
}

class _MarsGridPainter extends CustomPainter {
  _MarsGridPainter({required this.mathModel, required this.transformListenable})
    : super(repaint: transformListenable);

  final RoverMapViewportMath mathModel;
  final TransformationController transformListenable;

  static const _niceStepsDeg = <double>[
    0.001,
    0.002,
    0.005,
    0.01,
    0.02,
    0.05,
    0.1,
    0.2,
    0.5,
    1.0,
    2.0,
    5.0,
    10.0,
    20.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = ExplorerTheme.gridLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    GeoCoordinate topLeft;
    GeoCoordinate bottomRight;
    GeoCoordinate centerGeo;
    try {
      topLeft = mathModel.screenToGeo(Offset.zero, transformListenable);
      bottomRight = mathModel.screenToGeo(
        Offset(size.width, size.height),
        transformListenable,
      );
      centerGeo = mathModel.screenToGeo(
        Offset(size.width / 2, size.height / 2),
        transformListenable,
      );
    } on ArgumentError {
      return;
    }

    final minLat = math.min(topLeft.latitude, bottomRight.latitude);
    final maxLat = math.max(topLeft.latitude, bottomRight.latitude);
    final latSpan = (maxLat - minLat).abs();
    if (latSpan <= 0 || !latSpan.isFinite) return;

    final step = _pickStep(latSpan);
    final matrix = transformListenable.value;

    final startLat = (minLat / step).floor() * step;
    final endLat = (maxLat / step).ceil() * step;
    var drawn = 0;
    for (var lat = startLat; lat <= endLat && drawn < 12; lat += step) {
      if (lat < -90.0 || lat > 90.0) continue;
      final p = mathModel.geoToScreen(
        GeoCoordinate(
          latitude: lat,
          longitude: mathModel.projection.origin.longitude,
        ),
        matrix,
      );
      if (p.dy >= 0 && p.dy <= size.height) {
        canvas.drawLine(Offset(0, p.dy), Offset(size.width, p.dy), gridPaint);
      }
      drawn++;
    }

    final cosLat = math.cos(centerGeo.latitude * math.pi / 180).abs();
    final approxWidthKm =
        size.width / (mathModel.pixelsPerKm * matrix.getMaxScaleOnAxis());
    final lonSpan = cosLat > 0.05
        ? approxWidthKm / (marsMeanRadiusKm * (math.pi / 180) * cosLat)
        : 360.0;
    final lonStep = _pickStep(lonSpan);
    final minLon = centerGeo.longitude - lonSpan / 2;
    final maxLon = centerGeo.longitude + lonSpan / 2;
    final startLon = (minLon / lonStep).floor() * lonStep;
    final endLon = (maxLon / lonStep).ceil() * lonStep;

    drawn = 0;
    for (var lon = startLon; lon <= endLon && drawn < 12; lon += lonStep) {
      final wrapped = _wrapLon(lon);
      final p = mathModel.geoToScreen(
        GeoCoordinate(
          latitude: mathModel.projection.origin.latitude,
          longitude: wrapped,
        ),
        matrix,
      );
      if (p.dx >= 0 && p.dx <= size.width) {
        canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height), gridPaint);
      }
      drawn++;
    }
  }

  static double _pickStep(double span) {
    final target = span / 4.0;
    for (final step in _niceStepsDeg) {
      if (step >= target) return step;
    }
    return _niceStepsDeg.last;
  }

  static double _wrapLon(double degrees) {
    var d = degrees;
    while (d >= 180.0) {
      d -= 360.0;
    }
    while (d < -180.0) {
      d += 360.0;
    }
    return d;
  }

  @override
  bool shouldRepaint(covariant _MarsGridPainter oldDelegate) {
    return !identical(oldDelegate.mathModel, mathModel);
  }
}
