import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/expedition.dart';
import '../../domain/entities/rover.dart';
import '../../domain/usecases/load_rover_region.dart';
import '../../domain/usecases/save_expedition.dart';
import '../viewmodels/expedition_editor_viewmodel.dart';
import '../viewmodels/expeditions_viewmodel.dart';
import 'expedition_editor_page.dart';

/// Opens the editor with a route-scoped ViewModel built from the use cases
/// registered by the composition root. Successful saves refresh the shared
/// expeditions list immediately.
Future<void> openExpeditionEditor(
  BuildContext context, {
  Expedition? initial,
  RoverId rover = RoverId.perseverance,
}) {
  final loadRegion = context.read<LoadRoverRegion>();
  final saveExpedition = context.read<SaveExpedition>();
  final expeditions = context.read<ExpeditionsViewModel>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => ExpeditionEditorViewModel(
          loadRegion: loadRegion,
          saveExpedition: saveExpedition,
          initial: initial,
          initialRover: rover,
        )..initialize(),
        child: ExpeditionEditorPage(onSaved: (_) => expeditions.refresh()),
      ),
    ),
  );
}
