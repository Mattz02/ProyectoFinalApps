import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/rover.dart';
import '../viewmodels/explorer_viewmodel.dart';
import 'expedition_navigation.dart';
import 'expeditions_page.dart';
import 'explorer_page.dart';

/// Top-level navigation: Explore (historical data) and Expeditions (saved
/// hypothetical routes). IndexedStack keeps each tab's state alive.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final rover = context.select<ExplorerViewModel, RoverId>(
      (vm) => vm.selectedRover,
    );
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const ExplorerPage(),
          ExpeditionsPage(defaultRover: rover),
        ],
      ),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              key: const ValueKey('plan-from-explorer'),
              heroTag: 'plan-from-explorer',
              tooltip: 'Planificar una expedición en la región visible',
              onPressed: () => openExpeditionEditor(context, rover: rover),
              icon: const Icon(Icons.add_road),
              label: const Text('Planificar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            key: ValueKey('nav-explore'),
            icon: Icon(Icons.public_outlined),
            selectedIcon: Icon(Icons.public),
            label: 'Explorar',
          ),
          NavigationDestination(
            key: ValueKey('nav-expeditions'),
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Expediciones',
          ),
        ],
      ),
    );
  }
}
