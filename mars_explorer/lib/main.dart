import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/datasources/rover_asset_datasource.dart';
import 'data/repositories/rover_repository_impl.dart';
import 'domain/entities/rover.dart';
import 'domain/usecases/load_rover_region.dart';
import 'presentation/explorer_app.dart';
import 'presentation/viewmodels/explorer_viewmodel.dart';

void main() {
  final repository = RoverRepositoryImpl(RoverAssetDataSource(rootBundle));
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              ExplorerViewModel(LoadRoverRegion(repository))
                ..load(RoverId.perseverance),
        ),
      ],
      child: const ExplorerApp(),
    ),
  );
}
