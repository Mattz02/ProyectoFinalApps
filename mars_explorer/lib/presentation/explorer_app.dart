import 'package:flutter/material.dart';

import 'pages/explorer_page.dart';
import 'theme/explorer_theme.dart';

/// Root Material 3 explorer shell expecting an [ExplorerViewModel] Provider
/// above it in the widget tree.
class ExplorerApp extends StatelessWidget {
  const ExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Explorador de Marte',
      debugShowCheckedModeBanner: false,
      theme: ExplorerTheme.dark(),
      home: const ExplorerPage(),
    );
  }
}
