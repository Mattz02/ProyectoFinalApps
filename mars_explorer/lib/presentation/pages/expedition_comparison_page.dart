import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/usecases/compare_expeditions.dart';
import '../state/expedition_messages.dart';
import '../viewmodels/expeditions_viewmodel.dart';
import '../viewmodels/mission_budget_viewmodel.dart';
import '../widgets/mission_budget_panel.dart';

class ExpeditionComparisonPage extends StatefulWidget {
  const ExpeditionComparisonPage({super.key, required this.compare});

  final CompareExpeditions compare;

  @override
  State<ExpeditionComparisonPage> createState() => _ComparisonState();
}

class _ComparisonState extends State<ExpeditionComparisonPage> {
  int? _firstId;
  int? _secondId;

  Expedition? _find(List<Expedition> routes, int? id) {
    for (final route in routes) {
      if (route.id == id) return route;
    }
    return null;
  }

  String _label(Expedition route) =>
      '${route.name} · ${roverRegionLabel(route.rover)} · #${route.id}';

  Future<void> _pick(List<Expedition> routes, {required bool first}) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(first ? 'Elige la ruta A' : 'Elige la ruta B'),
          ),
          for (final route in routes)
            ListTile(
              key: ValueKey('compare-route-${route.id}'),
              title: Text(_label(route)),
              onTap: () => Navigator.of(context).pop(route.id),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (first && selected != _firstId) {
        _firstId = selected;
        _secondId = null;
      } else if (!first) {
        _secondId = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<ExpeditionsViewModel>();
    final budget = context.watch<MissionBudgetViewModel>();
    final routes = list.status == ExpeditionsStatus.ready
        ? list.expeditions.where((route) => !list.isDeleting(route.id)).toList()
        : <Expedition>[];
    final a = _find(routes, _firstId);
    final candidates = [
      if (a != null)
        for (final route in routes)
          if (route.id != a.id && route.rover == a.rover) route,
    ];
    final b = _find(candidates, _secondId);
    final assumptions = budget.assumptions;
    ExpeditionComparison? result;
    String? message;
    if (list.status == ExpeditionsStatus.error) {
      message = 'No se pudieron leer las expediciones guardadas.';
    } else if (list.status == ExpeditionsStatus.loading) {
      message = 'Cargando expediciones guardadas…';
    } else if (routes.isEmpty) {
      message = 'No hay expediciones disponibles para comparar.';
    } else if (a == null) {
      message = 'Selecciona dos expediciones guardadas de la misma región.';
    } else if (candidates.isEmpty) {
      message = 'No hay otra expedición guardada en esta región.';
    } else if (b == null) {
      message = 'Selecciona una segunda ruta de la misma región.';
    } else if (assumptions == null) {
      message = 'Corrige los supuestos para ver la comparación.';
    } else {
      try {
        result = widget.compare(a, b, assumptions);
      } on ArgumentError {
        message = 'El cálculo no se pudo representar. Revisa los supuestos.';
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Comparar expediciones')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            OutlinedButton(
              key: const ValueKey('compare-select-a'),
              onPressed: routes.isEmpty
                  ? null
                  : () => _pick(routes, first: true),
              child: Text(a == null ? 'Elegir ruta A' : 'A: ${_label(a)}'),
            ),
            OutlinedButton(
              key: const ValueKey('compare-select-b'),
              onPressed: candidates.isEmpty
                  ? null
                  : () => _pick(candidates, first: false),
              child: Text(b == null ? 'Elegir ruta B' : 'B: ${_label(b)}'),
            ),
            const SizedBox(height: 12),
            if (message != null)
              Semantics(liveRegion: true, child: Text(message)),
            if (list.status == ExpeditionsStatus.error)
              TextButton(
                onPressed: list.refresh,
                child: const Text('Reintentar'),
              ),
            if (a != null && b != null) ...[
              const SizedBox(height: 12),
              const MissionBudgetForm(),
            ],
            if (result != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  'Diferencia (B − A): '
                  '${budgetNumber(result.deltaDistanceKm, signed: true)} km · '
                  '${budgetNumber(result.deltaMovingHours, signed: true)} h en movimiento',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 12),
              MissionEstimateCard(
                heading: 'A · ${a!.name}',
                distanceKm: result.a.distanceKm,
                pointCount: result.a.pointCount,
                estimate: result.a.estimate,
              ),
              const SizedBox(height: 8),
              MissionEstimateCard(
                heading: 'B · ${b!.name}',
                distanceKm: result.b.distanceKm,
                pointCount: result.b.pointCount,
                estimate: result.b.estimate,
              ),
            ],
            const SizedBox(height: 12),
            const Text(missionBudgetDisclaimer),
          ],
        ),
      ),
    );
  }
}
