import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/entities/rover.dart';
import '../../domain/errors/expedition_failure.dart';
import '../../domain/usecases/calculate_mission_budget.dart';
import '../../domain/usecases/compare_expeditions.dart';
import '../../domain/usecases/get_expedition.dart';
import '../state/expedition_messages.dart';
import '../theme/explorer_theme.dart';
import '../viewmodels/expeditions_viewmodel.dart';
import '../viewmodels/mission_budget_viewmodel.dart';
import 'expedition_comparison_page.dart';
import 'expedition_navigation.dart';

/// Saved expeditions: open, edit and delete offline.
class ExpeditionsPage extends StatelessWidget {
  const ExpeditionsPage({super.key, this.defaultRover = RoverId.perseverance});

  /// Region preselected when creating a new expedition from this screen.
  final RoverId defaultRover;

  void _openComparison(BuildContext context) {
    final compare = context.read<CompareExpeditions>();
    final calculate = context.read<CalculateMissionBudget>();
    final list = context.read<ExpeditionsViewModel>();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: list,
          child: ChangeNotifierProvider(
            create: (_) => MissionBudgetViewModel(calculate),
            child: ExpeditionComparisonPage(compare: compare),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, Expedition summary) async {
    final messenger = ScaffoldMessenger.of(context);
    final list = context.read<ExpeditionsViewModel>();
    try {
      // Re-read the committed record so the editor never starts from a
      // stale list snapshot.
      final fresh = await context.read<GetExpedition>()(summary.id);
      if (!context.mounted) return;
      await openExpeditionEditor(context, initial: fresh, rover: fresh.rover);
    } on ExpeditionFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            failure.kind == ExpeditionFailureKind.notFound
                ? 'Esa expedición ya no existe. Se actualizó la lista.'
                : 'No se pudo abrir la expedición. Reintenta.',
          ),
        ),
      );
      await list.refresh();
    }
  }

  Future<void> _confirmDelete(BuildContext context, Expedition item) async {
    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<ExpeditionsViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar expedición?'),
        content: Text(
          'Se eliminará «${item.name}» con sus ${item.points.length} puntos. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('cancel-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: ExplorerTheme.errorRose,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await vm.delete(item.id);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Expedición «${item.name}» eliminada.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExpeditionsViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mis expediciones',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const ValueKey('open-expedition-comparison'),
            tooltip: 'Comparar expediciones',
            onPressed: vm.status == ExpeditionsStatus.ready
                ? () => _openComparison(context)
                : null,
            icon: const Icon(Icons.compare_arrows),
          ),
          IconButton(
            tooltip: 'Actualizar lista',
            onPressed: vm.status == ExpeditionsStatus.loading
                ? null
                : context.read<ExpeditionsViewModel>().refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('new-expedition'),
        onPressed: () => openExpeditionEditor(context, rover: defaultRover),
        icon: const Icon(Icons.add_road),
        label: const Text('Nueva expedición'),
      ),
      body: SafeArea(
        child: switch (vm.status) {
          ExpeditionsStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          ExpeditionsStatus.error => _ListMessage(
            icon: Icons.error_outline,
            iconColor: ExplorerTheme.errorRose,
            title: 'No se pudo leer el almacenamiento local',
            body: vm.errorMessage ?? 'Reintenta en unos segundos.',
            action: FilledButton.icon(
              key: const ValueKey('retry-expeditions'),
              onPressed: context.read<ExpeditionsViewModel>().refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ),
          ExpeditionsStatus.empty => _ListMessage(
            icon: Icons.route_outlined,
            iconColor: ExplorerTheme.plannedRoute,
            title: 'Aún no tienes expediciones',
            body:
                'Planifica una ruta hipotética sobre Jezero o Gale. '
                'Se guarda en este dispositivo y funciona sin conexión.',
            action: FilledButton.icon(
              onPressed: () =>
                  openExpeditionEditor(context, rover: defaultRover),
              icon: const Icon(Icons.add_road),
              label: const Text('Planificar expedición'),
            ),
          ),
          ExpeditionsStatus.ready => ListView.separated(
            key: const ValueKey('expeditions-list'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            itemCount: vm.expeditions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = vm.expeditions[index];
              return _ExpeditionCard(
                key: ValueKey('expedition-${item.id}'),
                expedition: item,
                totalKm: vm.totalKmOf(item),
                deleting: vm.isDeleting(item.id),
                onOpen: () => _open(context, item),
                onDelete: () => _confirmDelete(context, item),
              );
            },
          ),
        },
      ),
    );
  }
}

class _ExpeditionCard extends StatelessWidget {
  const _ExpeditionCard({
    super.key,
    required this.expedition,
    required this.totalKm,
    required this.deleting,
    required this.onOpen,
    required this.onDelete,
  });

  final Expedition expedition;
  final double totalKm;
  final bool deleting;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final region = roverRegionLabel(expedition.rover);
    final distance = formatModeledDistance(totalKm);
    final updated = formatUtc(expedition.updatedAtUtc);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: deleting ? null : onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 56,
                decoration: BoxDecoration(
                  color: ExplorerTheme.plannedRoute,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  button: true,
                  label:
                      'Expedición ${expedition.name}, $region, '
                      '${expedition.points.length} puntos, distancia modelada $distance, '
                      'actualizada $updated. Toca para abrir y editar.',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expedition.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        region,
                        style: textTheme.bodySmall?.copyWith(
                          color: ExplorerTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          _Metric(
                            icon: Icons.place_outlined,
                            text: '${expedition.points.length} puntos',
                          ),
                          _Metric(
                            icon: Icons.straighten,
                            text: '$distance (modelo)',
                          ),
                          _Metric(icon: Icons.schedule, text: updated),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              deleting
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      key: ValueKey('delete-expedition-${expedition.id}'),
                      tooltip: 'Eliminar ${expedition.name}',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: ExplorerTheme.errorRose,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: ExplorerTheme.secondaryIceBlue),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium
                ?.merge(ExplorerTheme.tabularStyle)
                .copyWith(color: ExplorerTheme.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _ListMessage extends StatelessWidget {
  const _ListMessage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.action,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: iconColor),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: ExplorerTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            action,
          ],
        ),
      ),
    );
  }
}
