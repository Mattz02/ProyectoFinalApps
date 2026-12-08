import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/mission_budget.dart';
import '../theme/explorer_theme.dart';
import '../viewmodels/mission_budget_viewmodel.dart';

const missionBudgetDisclaimer =
    'Simulación educativa. Solo estima tiempo en movimiento para el trayecto '
    'dibujado, sin sumar un regreso. No considera pendientes, obstáculos, '
    'descansos ni recursos reales; no evalúa la seguridad de una ruta.';

String budgetNumber(double value, {bool signed = false}) {
  if (value == 0) return '0,00';
  final magnitude = value.abs();
  final digits = magnitude >= 1e6 || magnitude < 0.005
      ? magnitude.toStringAsExponential(2)
      : magnitude.toStringAsFixed(2);
  final sign = value < 0 ? '−' : (signed ? '+' : '');
  return '$sign${digits.replaceAll('.', ',')}';
}

class MissionBudgetForm extends StatelessWidget {
  const MissionBudgetForm({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MissionBudgetViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Supuestos del modelo',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        const Text(
          'Ajusta los valores de esta sesión. No se guardan con la expedición.',
        ),
        for (final field in BudgetField.values)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextFormField(
              key: ValueKey('budget-${field.name}'),
              initialValue: vm.text(field),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              maxLength: MissionBudgetViewModel.maxInputLength,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => null,
              textInputAction: field == BudgetField.reserve
                  ? TextInputAction.done
                  : TextInputAction.next,
              decoration: InputDecoration(
                labelText: field.label,
                errorText: vm.error(field),
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => vm.setText(field, value),
            ),
          ),
      ],
    );
  }
}

class MissionEstimateCard extends StatelessWidget {
  const MissionEstimateCard({
    super.key,
    required this.heading,
    required this.distanceKm,
    required this.estimate,
    this.pointCount,
  });

  final String heading;
  final double distanceKm;
  final MissionEstimate estimate;
  final int? pointCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numbers = theme.textTheme.bodyMedium?.merge(
      ExplorerTheme.tabularStyle,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (pointCount != null) Text('$pointCount puntos'),
            Text(
              'Distancia modelada: ${budgetNumber(distanceKm)} km',
              style: numbers,
            ),
            Text(
              'Tiempo en movimiento: ${budgetNumber(estimate.movingHours)} h',
              style: numbers,
            ),
            Text(
              'Tiempo utilizable: ${budgetNumber(estimate.usableHours)} h',
              style: numbers,
            ),
            Text(
              'Saldo de tiempo: ${budgetNumber(estimate.remainingHours, signed: true)} h',
              style: numbers,
            ),
            const SizedBox(height: 8),
            Text(
              estimate.withinBudget
                  ? 'Dentro del presupuesto modelado'
                  : 'Excede el presupuesto modelado',
              style: theme.textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}
