import 'package:flutter/material.dart';

import 'pages/home_shell.dart';
import 'theme/explorer_theme.dart';

/// Root of the full application: Explore + Expeditions navigation. Expects
/// the ViewModels and use cases registered by the composition root above it.
class MarsExplorerApp extends StatelessWidget {
  const MarsExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Explorador de Marte',
      debugShowCheckedModeBanner: false,
      theme: ExplorerTheme.dark(),
      home: const HomeShell(),
    );
  }
}
