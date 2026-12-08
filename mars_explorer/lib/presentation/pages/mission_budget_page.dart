import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/mission_budget_viewmodel.dart';
import '../widgets/mission_budget_panel.dart';

class MissionBudgetPage extends StatelessWidget {
  const MissionBudgetPage({super.key, required this.distanceKm});

  final double distanceKm;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MissionBudgetViewModel>();
    final estimate = vm.estimate(distanceKm);
    return Scaffold(
      appBar: AppBar(title: const Text('Presupuesto de misión')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const MissionBudgetForm(),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: estimate != null
                  ? MissionEstimateCard(
                      heading: 'Estimación de la ruta',
                      distanceKm: distanceKm,
                      estimate: estimate,
                    )
                  : Text(
                      vm.assumptions == null
                          ? 'Corrige los supuestos para ver la estimación.'
                          : 'El cálculo excede el rango numérico. Aumenta la velocidad.',
                    ),
            ),
            const SizedBox(height: 12),
            const Text(missionBudgetDisclaimer),
          ],
        ),
      ),
    );
  }
}
