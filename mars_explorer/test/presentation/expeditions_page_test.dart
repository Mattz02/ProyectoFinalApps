import 'dart:async';

import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/usecases/calculate_mission_budget.dart';
import 'package:explorador_marte/domain/usecases/compare_expeditions.dart';
import 'package:explorador_marte/domain/usecases/delete_expedition.dart';
import 'package:explorador_marte/domain/usecases/get_expedition.dart';
import 'package:explorador_marte/domain/usecases/list_expeditions.dart';
import 'package:explorador_marte/domain/usecases/load_rover_region.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:explorador_marte/presentation/pages/expedition_editor_page.dart';
import 'package:explorador_marte/presentation/pages/expeditions_page.dart';
import 'package:explorador_marte/presentation/theme/explorer_theme.dart';
import 'package:explorador_marte/presentation/viewmodels/expedition_editor_viewmodel.dart';
import 'package:explorador_marte/presentation/viewmodels/expeditions_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'expedition_editor_viewmodel_test.dart'
    as editor
    show FakeExpeditionRepository, FakeRoverRepository, at;
import 'expeditions_viewmodel_test.dart' hide main;

void main() {
  late ListFakeRepository repo;
  late ExpeditionsViewModel vm;

  Future<void> pumpPage(
    WidgetTester tester, {
    List<Expedition> initial = const [],
    Size size = const Size(800, 1000),
    double textScale = 1.0,
    editor.FakeExpeditionRepository? saveRepo,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    repo = ListFakeRepository(initial);
    final sharedRepo = saveRepo ?? repo;
    vm = ExpeditionsViewModel(
      listExpeditions: ListExpeditions(sharedRepo),
      deleteExpedition: DeleteExpedition(sharedRepo),
    );
    addTearDown(vm.dispose);
    await vm.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CalculateMissionBudget>.value(
            value: const CalculateMissionBudget(),
          ),
          Provider<CompareExpeditions>.value(value: const CompareExpeditions()),
          ChangeNotifierProvider<ExpeditionsViewModel>.value(value: vm),
          Provider<GetExpedition>.value(value: GetExpedition(sharedRepo)),
          Provider<LoadRoverRegion>.value(
            value: LoadRoverRegion(editor.FakeRoverRepository()),
          ),
          Provider<SaveExpedition>.value(
            value: SaveExpedition(
              saveRepo ?? editor.FakeExpeditionRepository(),
            ),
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

  testWidgets(
    'AC16 compares distinct routes of the same region at large text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(
        tester,
        size: const Size(360, 640),
        textScale: 2,
        initial: [
          buildExpedition(1, 'Ruta', lats: [18.40, 18.45]),
          buildExpedition(2, 'Ruta', lats: [18.40, 18.50]),
          buildExpedition(3, 'Gale', rover: RoverId.curiosity),
        ],
      );
      final compare = find.byKey(const ValueKey('open-expedition-comparison'));
      expect(
        tester.widget<IconButton>(compare).tooltip,
        'Comparar expediciones',
      );
      await tester.tap(compare);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-select-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-route-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-select-b')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('compare-route-1')), findsNothing);
      expect(find.byKey(const ValueKey('compare-route-3')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('compare-route-2')));
      await tester.pumpAndSettle();

      // The second synthetic meridian route is 0.05° longer; at 4 km/h
      // the delta is 2.9579 km and 0.7395 h before display rounding.
      const difference = 'Diferencia (B − A): +2,96 km · +0,74 h en movimiento';
      final result = find.text(difference);
      final scroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(result, 150, scrollable: scroll);
      expect(result, findsOneWidget);
      expect(tester.getSemantics(result).label, contains('Diferencia (B − A)'));
      final speed = find.byKey(const ValueKey('budget-speed'));
      await tester.scrollUntilVisible(speed, -150, scrollable: scroll);
      await tester.enterText(speed, '0');
      await tester.pumpAndSettle();
      final invalid = find.text(
        'Corrige los supuestos para ver la comparación.',
      );
      await tester.scrollUntilVisible(invalid, -100, scrollable: scroll);
      expect(invalid, findsOneWidget);
      expect(result, findsNothing);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets('AC08 pending save locks the draft and refreshes the list once', (
    tester,
  ) async {
    final write = Completer<void>();
    final storage = editor.FakeExpeditionRepository()..gate = write;
    await pumpPage(tester, saveRepo: storage);
    await tester.tap(find.byKey(const ValueKey('new-expedition')));
    await tester.pumpAndSettle();
    final editorPage = find.byType(ExpeditionEditorPage);
    final editorVm = tester
        .element(editorPage)
        .read<ExpeditionEditorViewModel>();
    final name = find.byKey(const ValueKey('expedition-name'));
    await tester.enterText(name, 'Ruta pendiente');
    editorVm.addPoint(editor.at(18.44, 77.45));
    editorVm.addPoint(editor.at(18.45, 77.45));
    final order = editorVm.coordinates;
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('save-expedition')));
    await tester.pump();
    expect(editorVm.isSaving, isTrue);
    expect(vm.expeditions, isEmpty);
    expect(storage.createCalls, 1);
    final navigator = Navigator.of(tester.element(editorPage));
    await navigator.maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(editorPage, findsOneWidget);
    expect(find.text('¿Descartar cambios?'), findsNothing);
    expect(tester.widget<TextField>(name).enabled, isFalse);
    expect(find.byType(BackButton), findsNothing);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('reverse-route')))
          .onPressed,
      isNull,
    );
    editorVm.setName('No se debe aplicar');
    editorVm.reverseRoute();
    editorVm.removePoint(0);
    expect(editorVm.undo(), isFalse);
    expect(await editorVm.save(), isNull);
    expect(editorVm.name, 'Ruta pendiente');
    expect(editorVm.coordinates, order);
    expect(storage.createCalls, 1);

    write.complete();
    await tester.pumpAndSettle();
    expect(editorVm.isDirty, isFalse);
    final committed = vm.expeditions.single;
    expect(committed.name, 'Ruta pendiente');
    expect(committed.coordinates, order);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(editorPage, findsNothing);
    expect(find.byKey(ValueKey('expedition-${committed.id}')), findsOneWidget);
    expect(storage.createCalls, 1);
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
