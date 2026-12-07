import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/usecases/delete_expedition.dart';
import 'package:explorador_marte/domain/usecases/get_expedition.dart';
import 'package:explorador_marte/domain/usecases/list_expeditions.dart';
import 'package:explorador_marte/domain/usecases/load_rover_region.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:explorador_marte/presentation/pages/expeditions_page.dart';
import 'package:explorador_marte/presentation/theme/explorer_theme.dart';
import 'package:explorador_marte/presentation/viewmodels/expeditions_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'expedition_editor_viewmodel_test.dart'
    as editor
    show FakeExpeditionRepository, FakeRoverRepository;
import 'expeditions_viewmodel_test.dart' hide main;

void main() {
  late ListFakeRepository repo;
  late ExpeditionsViewModel vm;

  Future<void> pumpPage(
    WidgetTester tester, {
    List<Expedition> initial = const [],
    Size size = const Size(800, 1000),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    repo = ListFakeRepository(initial);
    vm = ExpeditionsViewModel(
      listExpeditions: ListExpeditions(repo),
      deleteExpedition: DeleteExpedition(repo),
    );
    addTearDown(vm.dispose);
    await vm.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpeditionsViewModel>.value(value: vm),
          Provider<GetExpedition>.value(value: GetExpedition(repo)),
          Provider<LoadRoverRegion>.value(
            value: LoadRoverRegion(editor.FakeRoverRepository()),
          ),
          Provider<SaveExpedition>.value(
            value: SaveExpedition(editor.FakeExpeditionRepository()),
          ),
        ],
        child: MaterialApp(
          theme: ExplorerTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const ExpeditionsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty state', (tester) async {
    await pumpPage(tester);
    expect(find.text('Aún no tienes expediciones'), findsOneWidget);
    expect(find.byKey(const ValueKey('expeditions-list')), findsNothing);
    expect(find.byKey(const ValueKey('new-expedition')), findsOneWidget);
  });

  testWidgets('cards show name, region and point count', (tester) async {
    await pumpPage(
      tester,
      initial: [
        buildExpedition(1, 'Ruta Alfa', lats: [18.40, 18.45, 18.47]),
        buildExpedition(2, 'Ruta Beta', rover: RoverId.curiosity),
      ],
    );
    expect(find.byKey(const ValueKey('expeditions-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('expedition-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('expedition-2')), findsOneWidget);
    expect(find.text('Ruta Alfa'), findsOneWidget);
    expect(find.text('Perseverance · Cráter Jezero'), findsOneWidget);
    expect(find.text('3 puntos'), findsOneWidget);
    expect(find.text('Ruta Beta'), findsOneWidget);
    expect(find.text('Curiosity · Cráter Gale–Mount Sharp'), findsOneWidget);
    expect(find.text('2 puntos'), findsOneWidget);
  });

  testWidgets('cancel keeps the item and nothing was deleted', (tester) async {
    await pumpPage(tester, initial: [buildExpedition(1, 'Ruta Alfa')]);
    await tester.tap(find.byKey(const ValueKey('delete-expedition-1')));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar expedición?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cancel-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('expedition-1')), findsOneWidget);
    expect(repo.deleteCalls, 0);
    expect(repo.items, hasLength(1));
  });

  testWidgets('confirm removes the item', (tester) async {
    await pumpPage(
      tester,
      initial: [buildExpedition(1, 'Ruta Alfa'), buildExpedition(2, 'Ruta B')],
    );
    await tester.tap(find.byKey(const ValueKey('delete-expedition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(repo.deletedIds, [1]);
    expect(find.byKey(const ValueKey('expedition-1')), findsNothing);
    expect(find.byKey(const ValueKey('expedition-2')), findsOneWidget);
    expect(find.textContaining('eliminada'), findsOneWidget);
  });

  testWidgets('failed delete keeps the item and shows the message', (
    tester,
  ) async {
    await pumpPage(tester, initial: [buildExpedition(1, 'Ruta Alfa')]);
    repo.deleteError = const ExpeditionFailure(
      kind: ExpeditionFailureKind.storage,
      message: 'x',
    );
    await tester.tap(find.byKey(const ValueKey('delete-expedition-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('expedition-1')), findsOneWidget);
    expect(
      find.text('No se pudo eliminar la expedición. Reintenta.'),
      findsOneWidget,
    );
  });

  testWidgets('error state shows retry which recovers', (tester) async {
    repo = ListFakeRepository([buildExpedition(1, 'Ruta Alfa')])
      ..listError = StateError('db');
    vm = ExpeditionsViewModel(
      listExpeditions: ListExpeditions(repo),
      deleteExpedition: DeleteExpedition(repo),
    );
    addTearDown(vm.dispose);
    await vm.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpeditionsViewModel>.value(value: vm),
          Provider<GetExpedition>.value(value: GetExpedition(repo)),
          Provider<LoadRoverRegion>.value(
            value: LoadRoverRegion(editor.FakeRoverRepository()),
          ),
          Provider<SaveExpedition>.value(
            value: SaveExpedition(editor.FakeExpeditionRepository()),
          ),
        ],
        child: MaterialApp(
          theme: ExplorerTheme.dark(),
          home: const ExpeditionsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('retry-expeditions')), findsOneWidget);
    expect(
      find.text('No se pudo leer el almacenamiento local'),
      findsOneWidget,
    );

    repo.listError = null;
    await tester.tap(find.byKey(const ValueKey('retry-expeditions')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('retry-expeditions')), findsNothing);
    expect(find.byKey(const ValueKey('expedition-1')), findsOneWidget);
  });

  testWidgets('360x640 at text scale 2.0 does not throw', (tester) async {
    await pumpPage(
      tester,
      size: const Size(360, 640),
      textScale: 2.0,
      initial: [
        buildExpedition(
          1,
          'Una expedición con un nombre bastante largo para forzar el ajuste',
          lats: [18.40, 18.45, 18.47],
        ),
        buildExpedition(2, 'Ruta B', rover: RoverId.curiosity),
      ],
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('delete-expedition-1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('cancel-delete')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state 360x640 at text scale 2.0 does not throw', (
    tester,
  ) async {
    await pumpPage(tester, size: const Size(360, 640), textScale: 2.0);
    expect(tester.takeException(), isNull);
  });
}
