import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/main.dart' as app;
import 'package:explorador_marte/presentation/pages/expedition_editor_page.dart';
import 'package:explorador_marte/presentation/viewmodels/expedition_editor_viewmodel.dart';
import 'package:explorador_marte/presentation/widgets/rover_map.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsOneWidget);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'NFR06 fixed map and editor profile workload',
    skip: !kProfileMode,
    (tester) async {
      app.main();
      final map = find.byType(RoverMap);
      await waitFor(tester, map);
      await tester.pumpAndSettle();
      await binding.watchPerformance(() async {
        final center = tester.getCenter(
          find.descendant(of: map, matching: find.byType(InteractiveViewer)),
        );
        await tester.timedDragFrom(
          center,
          const Offset(45, 24),
          const Duration(milliseconds: 600),
        );
        final left = await tester.startGesture(center - const Offset(16, 0));
        final right = await tester.startGesture(center + const Offset(16, 0));
        for (var step = 0; step < 16; step++) {
          await left.moveBy(const Offset(-2, 0));
          await right.moveBy(const Offset(2, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await left.up();
        await right.up();
        await tester.pumpAndSettle();
      }, reportKey: 'explorer_pan_zoom');

      await tester.tap(find.text('Planificar'));
      final planningMap = find.byKey(const ValueKey('planning-map'));
      await waitFor(tester, planningMap);
      await tester.pumpAndSettle();
      final vm = tester
          .element(find.byType(ExpeditionEditorPage))
          .read<ExpeditionEditorViewModel>();
      for (final size in [2, 20, 200]) {
        while (vm.points.length < size) {
          final index = vm.points.length;
          // Synthetic route within verified Jezero planning bounds. This seeds
          // state outside the timing window; reorder/undo is the measured edit.
          vm.addPoint(
            GeoCoordinate(
              latitude: 18.44 + (index % 20) * 0.0002,
              longitude: 77.45 + (index ~/ 20) * 0.0002,
            ),
          );
        }
        await tester.pumpAndSettle();
        expect(vm.points, hasLength(size));
        await binding.watchPerformance(() async {
          for (var i = 0; i < 12; i++) {
            vm.reverseRoute();
            await tester.pump(const Duration(milliseconds: 16));
            vm.undo();
            await tester.pump(const Duration(milliseconds: 16));
          }
          await tester.pumpAndSettle();
        }, reportKey: 'editor_${size}_points');
      }
    },
  );
}
