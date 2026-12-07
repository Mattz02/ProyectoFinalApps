import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/entities/geo_coordinate.dart';
import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/services/geometry/mars_geometry.dart';
import '../../domain/usecases/calculate_mission_budget.dart';
import '../state/expedition_messages.dart';
import '../theme/explorer_theme.dart';
import '../viewmodels/expedition_editor_viewmodel.dart';
import '../viewmodels/mission_budget_viewmodel.dart';
import '../widgets/rover_map.dart';
import 'mission_budget_page.dart';

/// Expedition planning screen. Expects an [ExpeditionEditorViewModel]
/// provided for this route. [onSaved] runs after every successful write so
/// app-scoped lists can refresh immediately.
class ExpeditionEditorPage extends StatefulWidget {
  const ExpeditionEditorPage({super.key, this.onSaved});

  final ValueChanged<Expedition>? onSaved;

  @override
  State<ExpeditionEditorPage> createState() => _ExpeditionEditorPageState();
}

class _ExpeditionEditorPageState extends State<ExpeditionEditorPage> {
  late final TextEditingController _nameController;
  MissionBudgetViewModel? _budget;
  // Keep the same EditableText (including its IME connection) when the
  // keyboard changes the available height and the editor becomes scrollable.
  final _headerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<ExpeditionEditorViewModel>().name,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budget?.dispose();
    super.dispose();
  }

  void _openBudget(ExpeditionEditorViewModel editor) {
    final budget = _budget ??= MissionBudgetViewModel(
      context.read<CalculateMissionBudget>(),
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: budget,
          child: MissionBudgetPage(distanceKm: editor.measurement.totalKm),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final vm = context.read<ExpeditionEditorViewModel>();
    if (vm.isSaving) return;
    final onSaved = widget.onSaved;
    FocusScope.of(context).unfocus();
    final saved = await vm.save();
    if (saved != null) onSaved?.call(saved);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (saved != null) {
      if (_nameController.text != saved.name) {
        _nameController.text = saved.name;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Expedición «${saved.name}» guardada.')),
      );
    } else if (vm.saveError != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(vm.saveError!),
          action: SnackBarAction(label: 'Reintentar', onPressed: _save),
        ),
      );
    } else if (vm.issues.isNotEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Revisa los avisos de la ruta antes de guardar.'),
        ),
      );
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Descartar cambios?'),
        content: const Text(
          'La expedición tiene cambios sin guardar. Si sales ahora se perderán.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('keep-editing'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Seguir editando'),
          ),
          FilledButton(
            key: const ValueKey('confirm-discard'),
            style: FilledButton.styleFrom(
              backgroundColor: ExplorerTheme.errorRose,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  void _handleMapTap(GeoCoordinate coordinate, RoverWaypoint? snapped) {
    final vm = context.read<ExpeditionEditorViewModel>();
    final result = vm.addPoint(coordinate, sourceWaypointId: snapped?.id);
    _reportAddResult(result, snapped: snapped);
  }

  void _reportAddResult(AddPointResult result, {RoverWaypoint? snapped}) {
    final vm = context.read<ExpeditionEditorViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case AddPointResult.added:
        final number = vm.points.length;
        SemanticsService.sendAnnouncement(
          View.of(context),
          snapped == null
              ? 'Punto $number añadido'
              : 'Punto $number añadido sobre el punto de paso ${snapped.id}',
          Directionality.of(context),
        );
      case AddPointResult.outsideRegion:
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Ese punto queda fuera de la región verificada '
              '(datos NASA + $_marginLabel). Elige un punto dentro del área del recorrido.',
            ),
          ),
        );
      case AddPointResult.limitReached:
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Alcanzaste el máximo de $expeditionMaxPoints puntos. Quita alguno para añadir otro.',
            ),
          ),
        );
      case AddPointResult.notReady:
        break;
    }
  }

  Future<void> _addByCoordinates() async {
    final coordinate = await showDialog<GeoCoordinate>(
      context: context,
      builder: (_) => const _CoordinateDialog(),
    );
    if (coordinate == null || !mounted) return;
    _reportAddResult(
      context.read<ExpeditionEditorViewModel>().addPoint(coordinate),
    );
  }

  Future<void> _changeRover(RoverId rover) async {
    await context.read<ExpeditionEditorViewModel>().selectRover(rover);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpeditionEditorViewModel>();
    return PopScope<Object?>(
      canPop: !vm.isSaving && !vm.isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || vm.isSaving) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard() && mounted && !vm.isSaving) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !vm.isSaving,
          title: Text(
            vm.isNew ? 'Nueva expedición' : 'Editar expedición',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              key: const ValueKey('open-mission-budget'),
              tooltip: 'Simular presupuesto de misión',
              onPressed:
                  vm.status == EditorStatus.ready &&
                      !vm.isSaving &&
                      vm.points.length >= 2
                  ? () => _openBudget(vm)
                  : null,
              icon: const Icon(Icons.calculate_outlined),
            ),
            IconButton(
              key: const ValueKey('undo-edit'),
              tooltip: 'Deshacer última edición de la ruta',
              onPressed: vm.canUndo
                  ? context.read<ExpeditionEditorViewModel>().undo
                  : null,
              icon: const Icon(Icons.undo),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: vm.isSaving
                  ? const SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            semanticsLabel: 'Guardando expedición',
                          ),
                        ),
                      ),
                    )
                  : IconButton.filled(
                      key: const ValueKey('save-expedition'),
                      tooltip: 'Guardar expedición',
                      onPressed: vm.status == EditorStatus.ready ? _save : null,
                      icon: const Icon(Icons.save_outlined),
                    ),
            ),
          ],
        ),
        body: SafeArea(child: _buildBody(context, vm)),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ExpeditionEditorViewModel vm) {
    switch (vm.status) {
      case EditorStatus.loading:
        return Center(
          child: Semantics(
            label: 'Cargando región ${roverRegionLabel(vm.rover)}',
            child: const CircularProgressIndicator(),
          ),
        );
      case EditorStatus.error:
        return _LoadErrorView(
          message: vm.loadError ?? 'No se pudo abrir el mapa local.',
          onRetry: context.read<ExpeditionEditorViewModel>().retryLoad,
        );
      case EditorStatus.ready:
        final region = vm.region!;
        return LayoutBuilder(
          builder: (context, constraints) {
            final header = _EditorHeader(
              key: _headerKey,
              nameController: _nameController,
              onNameChanged: context.read<ExpeditionEditorViewModel>().setName,
              onRoverSelected: _changeRover,
            );
            final map = _PlanningMap(region: region, onTap: _handleMapTap);
            final route = _RoutePanel(onAddByCoordinates: _addByCoordinates);

            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final shouldScroll = constraints.maxHeight < 600 || textScale > 1.3;
            if (!shouldScroll && constraints.maxWidth >= 720) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: map),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 380,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          const SizedBox(height: 8),
                          Expanded(child: route),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }
            if (shouldScroll) {
              // Short viewports or large text (AC21): scroll the whole
              // editor; map and route keep usable heights that grow with the
              // text so the legend and route header never squeeze them out.
              final grow = textScale.clamp(1.0, 2.0);
              // Keep off-screen controls in the focus traversal order.
              return SingleChildScrollView(
                key: const ValueKey('editor-scroll'),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const SizedBox(height: 8),
                    SizedBox(height: 300 + 120 * (grow - 1), child: map),
                    const SizedBox(height: 8),
                    SizedBox(height: 420 + 220 * (grow - 1), child: route),
                  ],
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: 8),
                  Expanded(flex: 5, child: map),
                  const SizedBox(height: 8),
                  Expanded(flex: 4, child: route),
                ],
              ),
            );
          },
        );
    }
  }
}

const String _marginLabel = '2 km';

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    super.key,
    required this.nameController,
    required this.onNameChanged,
    required this.onRoverSelected,
  });

  final TextEditingController nameController;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<RoverId> onRoverSelected;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpeditionEditorViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final nameIssue = vm.issues
        .where((issue) => issue.kind.name.startsWith('name'))
        .map(expeditionIssueMessage)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('expedition-name'),
          controller: nameController,
          enabled: !vm.isSaving,
          onChanged: onNameChanged,
          // Validation counts Unicode code points after trimming (matching
          // SQLite length()); TextField's own counter counts grapheme
          // clusters, so show the domain count instead.
          buildCounter:
              (_, {required currentLength, required isFocused, maxLength}) =>
                  Text(
                    '${nameController.text.trim().runes.length}/'
                    '$expeditionNameMaxLength',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Nombre de la expedición',
            hintText: 'Ej.: Delta occidental de Jezero',
            errorText: nameIssue,
            errorMaxLines: 3,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (!vm.canChangeRover)
              Chip(
                key: const ValueKey('region-locked'),
                avatar: const Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: ExplorerTheme.secondaryIceBlue,
                ),
                label: Text('Región: ${roverRegionLabel(vm.rover)}'),
              )
            else
              SegmentedButton<RoverId>(
                key: const ValueKey('region-selector'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: RoverId.perseverance,
                    label: Text('Jezero'),
                    tooltip: 'Región de Perseverance, Cráter Jezero',
                  ),
                  ButtonSegment(
                    value: RoverId.curiosity,
                    label: Text('Gale'),
                    tooltip: 'Región de Curiosity, Cráter Gale–Mount Sharp',
                  ),
                ],
                selected: {vm.rover},
                onSelectionChanged: vm.isSaving
                    ? null
                    : (selection) => onRoverSelected(selection.first),
              ),
            SegmentedButton<bool>(
              key: const ValueKey('planning-mode'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.pan_tool_alt_outlined, size: 18),
                  label: Text('Navegar', key: ValueKey('mode-navigate')),
                  tooltip: 'Desplazar y ampliar el mapa sin añadir puntos',
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.add_location_alt_outlined, size: 18),
                  label: Text('Añadir puntos', key: ValueKey('mode-add')),
                  tooltip: 'Tocar el mapa añade un punto de expedición',
                ),
              ],
              selected: {vm.planningMode},
              onSelectionChanged: vm.isSaving
                  ? null
                  : (selection) => context
                        .read<ExpeditionEditorViewModel>()
                        .setPlanningMode(selection.first),
            ),
          ],
        ),
        if (!vm.canChangeRover && vm.isNew)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Para cambiar de región, quita primero los puntos de la ruta.',
              style: textTheme.labelSmall?.copyWith(
                color: ExplorerTheme.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanningMap extends StatelessWidget {
  const _PlanningMap({required this.region, required this.onTap});

  final RoverRegion region;
  final PlanningTapCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpeditionEditorViewModel>();
    return Stack(
      children: [
        Positioned.fill(
          child: RoverMap(
            key: const ValueKey('planning-map'),
            region: region,
            onWaypointSelected: (_) {},
            plannedRoute: vm.coordinates,
            planningMode: vm.planningMode,
            onPlanningTap: vm.isSaving ? null : onTap,
          ),
        ),
        Positioned(
          left: 8,
          top: 56,
          child: IgnorePointer(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              child: vm.planningMode
                  ? const _ModeBadge(
                      key: ValueKey('badge-add'),
                      icon: Icons.add_location_alt_outlined,
                      label: 'Modo plan: toca para añadir',
                      color: ExplorerTheme.plannedRoute,
                    )
                  : const _ModeBadge(
                      key: ValueKey('badge-nav'),
                      icon: Icons.pan_tool_alt_outlined,
                      label: 'Navegación',
                      color: ExplorerTheme.textMuted,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: ExplorerTheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: ExplorerTheme.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _RoutePanel extends StatelessWidget {
  const _RoutePanel({required this.onAddByCoordinates});

  final VoidCallback onAddByCoordinates;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpeditionEditorViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final points = vm.points;
    final legs = vm.measurement.legsKm;
    final routeIssues = vm.issues
        .where((issue) => !issue.kind.name.startsWith('name'))
        .toList(growable: false);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: ExplorerTheme.surfaceLowest,
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        key: const ValueKey('route-total'),
                        label:
                            'Ruta de ${points.length} puntos, distancia total modelada '
                            '${formatModeledDistance(vm.measurement.totalKm)}',
                        excludeSemantics: true,
                        child: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Ruta · ${points.length}/$expeditionMaxPoints',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Total ${formatModeledDistance(vm.measurement.totalKm)}',
                              style: textTheme.titleSmall
                                  ?.merge(ExplorerTheme.tabularStyle)
                                  .copyWith(
                                    color: ExplorerTheme.plannedRoute,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('reverse-route'),
                      tooltip: 'Invertir el orden de la ruta',
                      onPressed: !vm.isSaving && points.length >= 2
                          ? context
                                .read<ExpeditionEditorViewModel>()
                                .reverseRoute
                          : null,
                      icon: const Icon(Icons.swap_vert),
                    ),
                    IconButton(
                      key: const ValueKey('add-by-coordinates'),
                      tooltip: 'Añadir punto por coordenadas',
                      onPressed: vm.isSaving || vm.isAtPointLimit
                          ? null
                          : onAddByCoordinates,
                      icon: const Icon(Icons.edit_location_alt_outlined),
                    ),
                  ],
                ),
                Text(
                  'Distancias modeladas sobre una esfera de radio '
                  '$marsMeanRadiusKm km. No garantizan transitabilidad ni '
                  'seguridad del terreno.',
                  style: textTheme.labelSmall?.copyWith(
                    color: ExplorerTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (routeIssues.isNotEmpty)
            Container(
              key: const ValueKey('route-issues'),
              width: double.infinity,
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final issue in routeIssues)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 16,
                          color: ExplorerTheme.errorRose,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            expeditionIssueMessage(issue),
                            style: textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          Expanded(
            child: points.isEmpty
                ? _EmptyRoute(planningMode: vm.planningMode)
                : ReorderableListView.builder(
                    key: const ValueKey('route-list'),
                    buildDefaultDragHandles: false,
                    itemCount: points.length,
                    onReorderItem: (from, to) => context
                        .read<ExpeditionEditorViewModel>()
                        .movePoint(from, to),
                    itemBuilder: (context, index) => _RoutePointTile(
                      key: ValueKey('route-point-$index'),
                      index: index,
                      point: points[index],
                      count: points.length,
                      editingEnabled: !vm.isSaving,
                      legKm: index == 0 ? null : legs[index - 1],
                      outsideRegion: routeIssues.any(
                        (issue) => issue.pointIndex == index,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRoute extends StatelessWidget {
  const _EmptyRoute({required this.planningMode});

  final bool planningMode;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.route_outlined,
              size: 32,
              color: ExplorerTheme.plannedRoute,
            ),
            const SizedBox(height: 8),
            Text(
              'Tu ruta está vacía',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              planningMode
                  ? 'Toca el mapa para añadir el primer punto, o usa el botón de coordenadas.'
                  : 'Activa «Añadir puntos» y toca el mapa, o añade un punto por coordenadas.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: ExplorerTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutePointTile extends StatelessWidget {
  const _RoutePointTile({
    super.key,
    required this.index,
    required this.point,
    required this.count,
    required this.editingEnabled,
    required this.legKm,
    required this.outsideRegion,
  });

  final int index;
  final ExpeditionPoint point;
  final int count;
  final bool editingEnabled;
  final double? legKm;
  final bool outsideRegion;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ExpeditionEditorViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final number = index + 1;
    final coordinateText =
        '${point.coordinate.latitude.toStringAsFixed(5)}°, '
        '${point.coordinate.longitude.toStringAsFixed(5)}° E';
    final legText = legKm == null
        ? 'Inicio de la ruta'
        : 'Tramo $index→$number: ${formatModeledDistance(legKm!)}';
    final snapText = point.sourceWaypointId == null
        ? null
        : 'Sobre punto de paso ${point.sourceWaypointId}';

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ExplorerTheme.borderSubtle)),
        ),
        padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              enabled: editingEnabled,
              child: Semantics(
                label: editingEnabled
                    ? 'Arrastrar para reordenar el punto $number'
                    : null,
                child: const SizedBox(
                  width: 36,
                  height: 48,
                  child: Icon(
                    Icons.drag_indicator,
                    color: ExplorerTheme.textMuted,
                  ),
                ),
              ),
            ),
            CircleAvatar(
              radius: 14,
              backgroundColor: outsideRegion
                  ? ExplorerTheme.errorRose
                  : ExplorerTheme.plannedRoute,
              foregroundColor: ExplorerTheme.background,
              child: Text(
                '$number',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                label:
                    'Punto $number de $count, $coordinateText. $legText.'
                    '${snapText == null ? '' : ' $snapText.'}'
                    '${outsideRegion ? ' Fuera de la región verificada.' : ''}',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      legText,
                      style: textTheme.bodyMedium
                          ?.merge(ExplorerTheme.tabularStyle)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      coordinateText,
                      style: textTheme.bodySmall
                          ?.merge(ExplorerTheme.tabularStyle)
                          .copyWith(color: ExplorerTheme.textMuted),
                    ),
                    if (snapText != null)
                      Text(
                        snapText,
                        style: textTheme.labelSmall?.copyWith(
                          color: ExplorerTheme.secondaryIceBlue,
                        ),
                      ),
                    if (outsideRegion)
                      Text(
                        'Fuera de la región verificada',
                        style: textTheme.labelSmall?.copyWith(
                          color: ExplorerTheme.errorRose,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              key: ValueKey('move-up-$index'),
              tooltip: 'Subir el punto $number',
              onPressed: editingEnabled && index > 0
                  ? () => vm.movePoint(index, index - 1)
                  : null,
              icon: const Icon(Icons.arrow_upward, size: 20),
            ),
            IconButton(
              key: ValueKey('move-down-$index'),
              tooltip: 'Bajar el punto $number',
              onPressed: editingEnabled && index < count - 1
                  ? () => vm.movePoint(index, index + 1)
                  : null,
              icon: const Icon(Icons.arrow_downward, size: 20),
            ),
            IconButton(
              key: ValueKey('remove-point-$index'),
              tooltip: 'Quitar el punto $number',
              onPressed: editingEnabled ? () => vm.removePoint(index) : null,
              icon: const Icon(
                Icons.delete_outline,
                size: 20,
                color: ExplorerTheme.errorRose,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.message, required this.onRetry});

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
                  'No se pudo abrir la región para planificar',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const ValueKey('retry-editor-load'),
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

/// Accessible non-map alternative: enter a coordinate in decimal degrees
/// (comma or point as decimal separator, east-positive longitude).
class _CoordinateDialog extends StatefulWidget {
  const _CoordinateDialog();

  @override
  State<_CoordinateDialog> createState() => _CoordinateDialogState();
}

class _CoordinateDialogState extends State<_CoordinateDialog> {
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _longitudeFocus = FocusNode();
  String? _latitudeError;
  String? _longitudeError;

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    _longitudeFocus.dispose();
    super.dispose();
  }

  double? _parse(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  void _submit() {
    final latitude = _parse(_latitude.text);
    final longitude = _parse(_longitude.text);
    setState(() {
      _latitudeError =
          latitude == null ||
              !latitude.isFinite ||
              latitude < -90 ||
              latitude > 90
          ? 'Escribe una latitud entre -90 y 90 (p. ej. 18.4447).'
          : null;
      _longitudeError =
          longitude == null ||
              !longitude.isFinite ||
              longitude < -180 ||
              longitude >= 180
          ? 'Escribe una longitud este entre -180 y 180 (p. ej. 77.4509).'
          : null;
    });
    if (_latitudeError != null || _longitudeError != null) return;
    Navigator.of(context)
        .pop(GeoCoordinate(latitude: latitude!, longitude: longitude!));
  }

  @override
  Widget build(BuildContext context) {
    const keyboard = TextInputType.numberWithOptions(
      signed: true,
      decimal: true,
    );
    return AlertDialog(
      scrollable: true,
      title: const Text('Añadir punto por coordenadas'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Grados decimales: latitud planetocéntrica y longitud positiva al este.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: ExplorerTheme.textMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('coordinate-latitude'),
            controller: _latitude,
            keyboardType: keyboard,
            textInputAction: TextInputAction.next,
            onEditingComplete: _longitudeFocus.requestFocus,
            decoration: InputDecoration(
              labelText: 'Latitud (°)',
              errorText: _latitudeError,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('coordinate-longitude'),
            controller: _longitude,
            focusNode: _longitudeFocus,
            keyboardType: keyboard,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Longitud este (°)',
              errorText: _longitudeError,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('coordinate-submit'),
          onPressed: _submit,
          child: const Text('Añadir'),
        ),
      ],
    );
  }
}
