import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'data/database/app_database.dart';
import 'data/datasources/expedition_sqlite_datasource.dart';
import 'data/datasources/rover_asset_datasource.dart';
import 'data/repositories/expedition_repository_impl.dart';
import 'data/repositories/rover_repository_impl.dart';
import 'domain/entities/planning_region.dart';
import 'domain/entities/rover.dart';
import 'domain/usecases/calculate_mission_budget.dart';
import 'domain/usecases/compare_expeditions.dart';
import 'domain/usecases/delete_expedition.dart';
import 'domain/usecases/get_expedition.dart';
import 'domain/usecases/list_expeditions.dart';
import 'domain/usecases/load_rover_region.dart';
import 'domain/usecases/save_expedition.dart';
import 'presentation/mars_explorer_app.dart';
import 'presentation/viewmodels/expeditions_viewmodel.dart';
import 'presentation/viewmodels/explorer_viewmodel.dart';

/// Composition root: the only place that knows concrete data adapters.
void main() {
  final roverRepository = RoverRepositoryImpl(RoverAssetDataSource(rootBundle));
  // Single application-scoped database; the path resolves lazily on first
  // use so a failure is reported (and retried) through the repository.
  final database = AppDatabase(
    factory: databaseFactory,
    resolvePath: () async =>
        p.join(await getDatabasesPath(), 'mars_explorer.db'),
  );
  final expeditionRepository = ExpeditionRepositoryImpl(
    ExpeditionSqliteDataSource(database),
    loadPlanningRegion: (rover) async =>
        PlanningRegion.fromSnapshot(await roverRepository.load(rover)),
  );

  final loadRegion = LoadRoverRegion(roverRepository);
  final saveExpedition = SaveExpedition(expeditionRepository);
  const calculateBudget = CalculateMissionBudget();

  runApp(
    MultiProvider(
      providers: [
        Provider<CalculateMissionBudget>.value(value: calculateBudget),
        Provider<CompareExpeditions>.value(
          value: const CompareExpeditions(budget: calculateBudget),
        ),
        Provider<LoadRoverRegion>.value(value: loadRegion),
        Provider<SaveExpedition>.value(value: saveExpedition),
        Provider<GetExpedition>.value(
          value: GetExpedition(expeditionRepository),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ExplorerViewModel(loadRegion)..load(RoverId.perseverance),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpeditionsViewModel(
            listExpeditions: ListExpeditions(expeditionRepository),
            deleteExpedition: DeleteExpedition(expeditionRepository),
          )..load(),
        ),
      ],
      child: const MarsExplorerApp(),
    ),
  );
}
