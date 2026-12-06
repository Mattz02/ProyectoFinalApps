import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/services/geometry/mars_geometry.dart';
import '../theme/explorer_theme.dart';
import '../viewmodels/explorer_viewmodel.dart';
import '../widgets/rover_map.dart';

/// Main explore screen for switching Mars rover regions, inspecting traverses,
/// and viewing source-backed waypoint details offline.
class ExplorerPage extends StatefulWidget {
  const ExplorerPage({super.key});

  @override
  State<ExplorerPage> createState() => _ExplorerPageState();
}

class _ExplorerPageState extends State<ExplorerPage> {
  bool _showListOverDetail = false;

  void _selectWaypoint(ExplorerViewModel vm, RoverWaypoint waypoint) {
    setState(() {
      _showListOverDetail = false;
    });
    vm.selectWaypoint(waypoint);
  }

  void _showCoincidentList() {
    setState(() {
      _showListOverDetail = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExplorerViewModel>();
    final region = vm.region;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Explorador de Marte',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Fuentes y modelo científico',
            onPressed: () => _showTransparencySheet(context, region),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _RoverSelectorBar(
                selectedRover: vm.selectedRover,
                onSelect: (rover) {
                  setState(() {
                    _showListOverDetail = false;
                  });
                  context.read<ExplorerViewModel>().selectRover(rover);
                },
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildBody(context, vm)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ExplorerViewModel vm) {
    switch (vm.status) {
      case ExplorerStatus.initial:
      case ExplorerStatus.loading:
        return _LoadingView(rover: vm.selectedRover);
      case ExplorerStatus.error:
        return _ErrorView(
          message:
              vm.errorMessage ??
              'No se pudo abrir la instantánea local. Reintenta.',
          onRetry: () => context.read<ExplorerViewModel>().retry(),
        );
      case ExplorerStatus.empty:
        return _EmptyView(
          rover: vm.selectedRover,
          onRetry: () => context.read<ExplorerViewModel>().retry(),
        );
      case ExplorerStatus.ready:
        final region = vm.region;
        if (region == null) {
          return _LoadingView(rover: vm.selectedRover);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProvenanceBanner(
              region: region,
              onOpenDetails: () => _showTransparencySheet(context, region),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 720) {
                    return _WideExplorerBody(
                      region: region,
                      selectedWaypoint: vm.selectedWaypoint,
                      onWaypointSelected: (wp) => _selectWaypoint(vm, wp),
                      onClearSelection: vm.clearSelection,
                      onShowCoincidentInList: _showCoincidentList,
                    );
                  }
                  if (constraints.maxHeight < 260) {
                    return _ScrollableCompactBody(
                      region: region,
                      selectedWaypoint: vm.selectedWaypoint,
                      showListOverDetail: _showListOverDetail,
                      onWaypointSelected: (wp) => _selectWaypoint(vm, wp),
                      onShowList: () =>
                          setState(() => _showListOverDetail = true),
                      onShowDetail: () =>
                          setState(() => _showListOverDetail = false),
                      onClearSelection: vm.clearSelection,
                    );
                  }
                  return _CompactExplorerBody(
                    region: region,
                    selectedWaypoint: vm.selectedWaypoint,
                    showListOverDetail: _showListOverDetail,
                    onWaypointSelected: (wp) => _selectWaypoint(vm, wp),
                    onShowList: () =>
                        setState(() => _showListOverDetail = true),
                    onShowDetail: () =>
                        setState(() => _showListOverDetail = false),
                    onClearSelection: vm.clearSelection,
                  );
                },
              ),
            ),
          ],
        );
    }
  }

  void _showTransparencySheet(BuildContext context, RoverRegion? region) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ExplorerTheme.surface,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final sources = region?.sources ?? const <DataProvenance>[];
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Transparencia científica y fuentes',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ExplorerTheme.surfaceLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ExplorerTheme.borderSubtle),
                  ),
                  child: Text(
                    'Simulación educativa independiente sin conexión. No es un producto oficial de NASA/JPL ni implica respaldo institucional. No utilizar para navegación ni evaluación de seguridad del terreno.',
                    style: textTheme.bodySmall?.copyWith(
                      color: ExplorerTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Modelo cartográfico',
                  style: textTheme.titleSmall?.copyWith(
                    color: ExplorerTheme.secondaryIceBlue,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Radio medio volumétrico de Marte: $marsMeanRadiusKm km (NASA Mars Fact Sheet).\n'
                  '• Proyección local equirectangular centrada en la región con escala uniforme (no usa Web Mercator ni WGS84 terrestre).\n'
                  '• La escala gráfica es aproximada. La ausencia de un campo reportado se muestra como «No disponible» y nunca equivale a cero.',
                  style: textTheme.bodySmall?.copyWith(
                    color: ExplorerTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Instantáneas locales verificadas',
                  style: textTheme.titleSmall?.copyWith(
                    color: ExplorerTheme.primaryCopper,
                  ),
                ),
                const SizedBox(height: 6),
                if (sources.isEmpty)
                  Text(
                    'Carga una región para consultar el detalle de sus capas fuente.',
                    style: textTheme.bodySmall?.copyWith(
                      color: ExplorerTheme.textMuted,
                    ),
                  )
                else
                  for (final source in sources) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ExplorerTheme.surfaceLowest,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: ExplorerTheme.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            source.label,
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Crédito: ${source.credit}',
                            style: textTheme.bodySmall,
                          ),
                          Text(
                            'Instantánea: ${source.snapshotLabel}',
                            style: textTheme.bodySmall,
                          ),
                          Text(
                            'Referencia: ${source.coordinateReference}',
                            style: textTheme.bodySmall?.copyWith(
                              color: ExplorerTheme.textMuted,
                            ),
                          ),
                          Text(
                            'Origen: ${source.sourceUrl}',
                            style: textTheme.bodySmall?.copyWith(
                              color: ExplorerTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RoverSelectorBar extends StatelessWidget {
  const _RoverSelectorBar({
    required this.selectedRover,
    required this.onSelect,
  });

  final RoverId selectedRover;
  final ValueChanged<RoverId> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _RoverButton(
          key: const ValueKey('select-perseverance'),
          label: 'Perseverance',
          semanticsLabel: 'Explorar Perseverance, Cráter Jezero',
          selected: selectedRover == RoverId.perseverance,
          onPressed: () => onSelect(RoverId.perseverance),
        ),
        _RoverButton(
          key: const ValueKey('select-curiosity'),
          label: 'Curiosity',
          semanticsLabel: 'Explorar Curiosity, Cráter Gale–Mount Sharp',
          selected: selectedRover == RoverId.curiosity,
          onPressed: () => onSelect(RoverId.curiosity),
        ),
      ],
    );
  }
}

class _RoverButton extends StatelessWidget {
  const _RoverButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      selected ? Icons.check_circle_outline : Icons.radio_button_unchecked,
      size: 18,
    );
    final button = selected
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: icon,
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: icon,
            label: Text(label),
          );

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onPressed,
      child: ExcludeSemantics(child: button),
    );
  }
}

class _ProvenanceBanner extends StatelessWidget {
  const _ProvenanceBanner({required this.region, required this.onOpenDetails});

  final RoverRegion region;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final source = region.sources.isNotEmpty ? region.sources.last : null;
    final creditText = source?.credit ?? 'NASA/JPL-Caltech · MMGIS';
    final snapshotText = source?.snapshotLabel ?? 'Instantánea local';
    final crsText =
        source?.coordinateReference ??
        'Marte · latitud planetocéntrica y longitud este (°)';

    return InkWell(
      onTap: onOpenDetails,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: ExplorerTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ExplorerTheme.borderSubtle),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.offline_pin_outlined,
              size: 18,
              color: ExplorerTheme.secondaryIceBlue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$creditText · $snapshotText',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: ExplorerTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$crsText · ${region.waypoints.length} puntos · ${region.traverses.length} tramos',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall
                        ?.merge(ExplorerTheme.tabularStyle)
                        .copyWith(color: ExplorerTheme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WideExplorerBody extends StatelessWidget {
  const _WideExplorerBody({
    required this.region,
    required this.selectedWaypoint,
    required this.onWaypointSelected,
    required this.onClearSelection,
    required this.onShowCoincidentInList,
  });

  final RoverRegion region;
  final RoverWaypoint? selectedWaypoint;
  final ValueChanged<RoverWaypoint> onWaypointSelected;
  final VoidCallback onClearSelection;
  final VoidCallback onShowCoincidentInList;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Expanded(
                child: RoverMap(
                  region: region,
                  selectedWaypoint: selectedWaypoint,
                  onWaypointSelected: onWaypointSelected,
                  onShowCoincidentInList: onShowCoincidentInList,
                ),
              ),
              if (selectedWaypoint != null) ...[
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: SingleChildScrollView(
                    child: _WaypointDetailCard(
                      region: region,
                      waypoint: selectedWaypoint!,
                      onClose: onClearSelection,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 340,
          child: _WaypointsListPanel(
            region: region,
            selectedWaypoint: selectedWaypoint,
            onWaypointSelected: onWaypointSelected,
          ),
        ),
      ],
    );
  }
}

class _CompactExplorerBody extends StatelessWidget {
  const _CompactExplorerBody({
    required this.region,
    required this.selectedWaypoint,
    required this.showListOverDetail,
    required this.onWaypointSelected,
    required this.onShowList,
    required this.onShowDetail,
    required this.onClearSelection,
  });

  final RoverRegion region;
  final RoverWaypoint? selectedWaypoint;
  final bool showListOverDetail;
  final ValueChanged<RoverWaypoint> onWaypointSelected;
  final VoidCallback onShowList;
  final VoidCallback onShowDetail;
  final VoidCallback onClearSelection;

  @override
  Widget build(BuildContext context) {
    final showingDetail = selectedWaypoint != null && !showListOverDetail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: showingDetail ? 5 : 3,
          child: RoverMap(
            region: region,
            selectedWaypoint: selectedWaypoint,
            onWaypointSelected: onWaypointSelected,
            onShowCoincidentInList: onShowList,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: showingDetail ? 4 : 2,
          child: showingDetail
              ? SingleChildScrollView(
                  child: _WaypointDetailCard(
                    region: region,
                    waypoint: selectedWaypoint!,
                    onShowList: onShowList,
                    onClose: onClearSelection,
                  ),
                )
              : _WaypointsListPanel(
                  region: region,
                  selectedWaypoint: selectedWaypoint,
                  onWaypointSelected: onWaypointSelected,
                  onShowDetail: selectedWaypoint != null ? onShowDetail : null,
                ),
        ),
      ],
    );
  }
}

class _ScrollableCompactBody extends StatelessWidget {
  const _ScrollableCompactBody({
    required this.region,
    required this.selectedWaypoint,
    required this.showListOverDetail,
    required this.onWaypointSelected,
    required this.onShowList,
    required this.onShowDetail,
    required this.onClearSelection,
  });

  final RoverRegion region;
  final RoverWaypoint? selectedWaypoint;
  final bool showListOverDetail;
  final ValueChanged<RoverWaypoint> onWaypointSelected;
  final VoidCallback onShowList;
  final VoidCallback onShowDetail;
  final VoidCallback onClearSelection;

  @override
  Widget build(BuildContext context) {
    final showingDetail = selectedWaypoint != null && !showListOverDetail;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 220,
            child: RoverMap(
              region: region,
              selectedWaypoint: selectedWaypoint,
              onWaypointSelected: onWaypointSelected,
              onShowCoincidentInList: onShowList,
            ),
          ),
          const SizedBox(height: 8),
          if (showingDetail)
            _WaypointDetailCard(
              region: region,
              waypoint: selectedWaypoint!,
              onShowList: onShowList,
              onClose: onClearSelection,
            )
          else
            SizedBox(
              height: 220,
              child: _WaypointsListPanel(
                region: region,
                selectedWaypoint: selectedWaypoint,
                onWaypointSelected: onWaypointSelected,
                onShowDetail: selectedWaypoint != null ? onShowDetail : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _WaypointsListPanel extends StatelessWidget {
  const _WaypointsListPanel({
    required this.region,
    required this.selectedWaypoint,
    required this.onWaypointSelected,
    this.onShowDetail,
  });

  final RoverRegion region;
  final RoverWaypoint? selectedWaypoint;
  final ValueChanged<RoverWaypoint> onWaypointSelected;
  final VoidCallback? onShowDetail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final waypoints = region.waypoints;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: ExplorerTheme.surfaceLowest,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Puntos de paso (${waypoints.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onShowDetail != null)
                  TextButton(
                    onPressed: onShowDetail,
                    child: const Text('Ver detalle'),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: waypoints.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No hay puntos de paso en esta instantánea.',
                        style: textTheme.bodySmall?.copyWith(
                          color: ExplorerTheme.textMuted,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    key: const ValueKey('waypoints-list'),
                    itemCount: waypoints.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final wp = waypoints[index];
                      final isSelected = selectedWaypoint?.id == wp.id;
                      final solText = wp.sol != null
                          ? 'Sol ${wp.sol}'
                          : 'Sol no disponible';
                      return Semantics(
                        selected: isSelected,
                        button: true,
                        label:
                            'Punto ${wp.id}, $solText, latitud ${wp.coordinate.latitude.toStringAsFixed(4)}, longitud ${wp.coordinate.longitude.toStringAsFixed(4)} este',
                        child: ListTile(
                          key: ValueKey('waypoint-${wp.id}'),
                          selected: isSelected,
                          selectedTileColor: ExplorerTheme.secondaryIceBlue
                              .withValues(alpha: 0.14),
                          dense: true,
                          minTileHeight: 48,
                          leading: Icon(
                            isSelected
                                ? Icons.my_location
                                : Icons.place_outlined,
                            color: isSelected
                                ? ExplorerTheme.secondaryIceBlue
                                : ExplorerTheme.primaryCopper,
                          ),
                          title: Text(
                            'Punto ${wp.id} · $solText',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${wp.coordinate.latitude.toStringAsFixed(4)}°, '
                            '${wp.coordinate.longitude.toStringAsFixed(4)}° E',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall
                                ?.merge(ExplorerTheme.tabularStyle)
                                .copyWith(color: ExplorerTheme.textMuted),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: ExplorerTheme.secondaryIceBlue,
                                )
                              : const Icon(
                                  Icons.chevron_right,
                                  color: ExplorerTheme.textMuted,
                                ),
                          onTap: () => onWaypointSelected(wp),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _WaypointDetailCard extends StatelessWidget {
  const _WaypointDetailCard({
    required this.region,
    required this.waypoint,
    required this.onClose,
    this.onShowList,
  });

  final RoverRegion region;
  final RoverWaypoint waypoint;
  final VoidCallback onClose;
  final VoidCallback? onShowList;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final roverLabel = region.rover == RoverId.perseverance
        ? 'Perseverance (Jezero)'
        : 'Curiosity (Gale–Mount Sharp)';
    final source = region.sources.isNotEmpty ? region.sources.last : null;

    final solValue = waypoint.sol != null
        ? 'Sol ${waypoint.sol}'
        : 'No disponible';
    final elevationValue = waypoint.elevationMeters != null
        ? '${waypoint.elevationMeters!.toStringAsFixed(2)} m (areoide)'
        : 'No disponible';
    final distanceValue = waypoint.cumulativeDistanceMeters != null
        ? '${waypoint.cumulativeDistanceMeters!.toStringAsFixed(1)} m'
        : 'No disponible';
    final sourceValue = source != null
        ? '${source.credit} · ${source.label}'
        : 'No disponible';
    final snapshotValue = source?.snapshotLabel ?? 'No disponible';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.my_location,
                  size: 18,
                  color: ExplorerTheme.secondaryIceBlue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Punto ${waypoint.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onShowList != null)
                  TextButton(onPressed: onShowList, child: const Text('Lista')),
                IconButton(
                  tooltip: 'Cerrar detalle',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _DetailRow(label: 'Rover', value: roverLabel),
            _DetailRow(label: 'Sol', value: solValue),
            _DetailRow(
              label: 'Coordenadas',
              value:
                  '${waypoint.coordinate.latitude.toStringAsFixed(6)}°, '
                  '${waypoint.coordinate.longitude.toStringAsFixed(6)}° E',
              tabular: true,
            ),
            _DetailRow(
              label: 'Elevación reportada',
              value: elevationValue,
              tabular: true,
            ),
            _DetailRow(
              label: 'Distancia acumulada reportada',
              value: distanceValue,
              tabular: true,
            ),
            _DetailRow(label: 'Fuente', value: sourceValue),
            _DetailRow(label: 'Instantánea', value: snapshotValue),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = tabular
        ? textTheme.bodySmall?.merge(ExplorerTheme.tabularStyle)
        : textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        children: [
          Text(
            '$label:',
            style: textTheme.bodySmall?.copyWith(
              color: ExplorerTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: valueStyle?.copyWith(color: ExplorerTheme.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.rover});

  final RoverId rover;

  @override
  Widget build(BuildContext context) {
    final roverName = rover == RoverId.perseverance
        ? 'Perseverance · Cráter Jezero'
        : 'Curiosity · Cráter Gale–Mount Sharp';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Semantics(
          label: 'Cargando instantánea local de $roverName',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Cargando instantánea local…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                roverName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: ExplorerTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 36,
                  color: ExplorerTheme.errorRose,
                ),
                const SizedBox(height: 10),
                Text(
                  'No se pudo cargar la región',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'No se muestran recorridos ni puntos ficticios cuando la fuente falla.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: ExplorerTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const ValueKey('retry-load'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.rover, required this.onRetry});

  final RoverId rover;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.explore_off_outlined,
                  size: 36,
                  color: ExplorerTheme.textMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  'Sin datos en esta instantánea',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'La capa de ${rover.name} no contiene recorridos ni puntos de paso.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: ExplorerTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const ValueKey('retry-load'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
