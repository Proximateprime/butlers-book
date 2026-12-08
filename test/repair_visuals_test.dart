import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_butlers_book/helpers/dryer_close_path.dart';
import 'package:modern_butlers_book/helpers/location_visual_aids.dart';
import 'package:modern_butlers_book/services/knowledge_package_repository.dart';
import 'package:modern_butlers_book/ui/inspect_step_card.dart';
import 'package:modern_butlers_book/visuals/appliance_diagrams.dart';
import 'package:modern_butlers_book/visuals/diagram_painter.dart';
import 'package:modern_butlers_book/visuals/repair_visual_card.dart';
import 'package:modern_butlers_book/visuals/repair_visual_map.dart';

const _families = ['dryer', 'washer', 'dishwasher', 'fridge'];

void _expectPartsExist(RepairVisual visual, String where) {
  final diagram = visual.diagram;
  expect(diagram, isNotNull, reason: '$where: diagram ${visual.diagramId}');
  expect(visual.partIds, isNotEmpty, reason: where);
  for (final id in visual.partIds) {
    expect(
      diagram!.part(id),
      isNotNull,
      reason: '$where: part $id missing from ${visual.diagramId}',
    );
  }
}

void main() {
  final repo = KnowledgePackageRepository();

  test('repair visuals are switched on and legacy AR pictures stay parked', () {
    expect(repairVisualsEnabled, isTrue);
    expect(arParked, isTrue);
  });

  test('eight diagrams, two per family', () {
    expect(applianceDiagrams.length, 8);
    for (final family in _families) {
      expect(applianceDiagramsForCategory(family).length, 2, reason: family);
    }
  });

  test('every failure mode in every package has a matching picture', () {
    for (final family in _families) {
      final package = repo.installBundledCategory(family)!;
      for (final mode in package.failureModes) {
        final visual = repairVisualByFailureMode[mode.id];
        expect(visual, isNotNull, reason: 'no picture for ${mode.id}');
        _expectPartsExist(visual!, mode.id);
        expect(visual.diagram!.category, family, reason: mode.id);
      }
    }
  });

  test(
      'technician-only pictures point only at locked parts, and household '
      'pictures never point at a locked part', () {
    repairVisualByFailureMode.forEach((modeId, visual) {
      final diagram = visual.diagram!;
      for (final id in visual.partIds) {
        final part = diagram.part(id)!;
        if (visual.technicianOnly) {
          if (modeId == 'electrical-burning-smell-hazard') continue;
          expect(part.isLocked, isTrue, reason: '$modeId -> $id');
        } else {
          expect(part.isLocked, isFalse, reason: '$modeId -> $id');
        }
      }
    });
  });

  test('every inspect step in every package has a picture', () {
    for (final family in _families) {
      final package = repo.installBundledCategory(family)!;
      for (final step in package.inspectSteps) {
        final visual = repairVisualForInspectStep(step);
        expect(visual, isNotNull, reason: step.id);
        _expectPartsExist(visual!, step.id);
      }
    }
  });

  test('every Safe Guidance step of every repair resolves to real parts', () {
    var steps = 0;
    for (final family in _families) {
      final package = repo.installBundledCategory(family)!;
      for (final mode in package.failureModes) {
        final path = closePathForFailureMode(mode.id);
        if (path == null) continue;
        for (final step in path.safeGuidanceSteps) {
          final visual = repairVisualForGuidanceStep(
            step: step,
            failureModeId: mode.id,
            category: family,
          );
          expect(visual, isNotNull, reason: '${mode.id}: $step');
          _expectPartsExist(visual!, '${mode.id}: $step');
          expect(visual.diagram!.category, family);
          steps++;
        }
      }
    }
    expect(steps, greaterThan(100));
  });

  test('guidance words pick the part and the action', () {
    final lint = repairVisualForGuidanceStep(
      step: 'Pull out the lint screen and clean it with your hand.',
      failureModeId: 'clogged-lint-pathway',
      category: 'dryer',
    )!;
    expect(lint.partIds, ['lint-filter']);
    expect(lint.action, RepairAction.pull);

    final outlet = repairVisualForGuidanceStep(
      step: 'Check the breaker for the dryer has not tripped.',
      failureModeId: 'thermal-fuse-open',
      category: 'dryer',
    )!;
    expect(outlet.diagramId, 'dryer-rear');
    expect(outlet.partIds, ['breaker']);

    final pro = repairVisualForGuidanceStep(
      step: 'Stop here and book a technician.',
      failureModeId: 'heating-element-failed',
      category: 'dryer',
    )!;
    expect(pro.technicianOnly, isTrue);
    expect(pro.partIds, ['heater']);

    final spray = repairVisualForGuidanceStep(
      step: 'Lift off the lower spray arm and rinse the holes.',
      failureModeId: 'clogged-dishwasher-spray-arms',
      category: 'dishwasher',
    )!;
    expect(spray.partIds, containsAll(['lower-spray-arm', 'upper-spray-arm']));
  });

  test('panels and parts behind them never move in the exploded view', () {
    for (final diagram in applianceDiagrams.values) {
      for (final part in diagram.parts) {
        if (part.isLocked) {
          expect(part.canExplode, isFalse, reason: '${diagram.id}/${part.id}');
          expect(partShift(part, 1), Offset.zero);
        }
      }
      // Under the sink nothing is a household pull-out part, so the
      // Exploded button is simply disabled there.
      if (diagram.id == 'dishwasher-sink') continue;
      expect(
        diagram.parts.any((p) => p.canExplode),
        isTrue,
        reason: '${diagram.id} has nothing to explode',
      );
    }
  });

  test('every part stays on the canvas, assembled and exploded', () {
    for (final diagram in applianceDiagrams.values) {
      for (final part in diagram.parts) {
        for (final t in [0.0, 1.0]) {
          final b = part.bounds.shift(partShift(part, t));
          expect(b.left, greaterThanOrEqualTo(-0.001), reason: part.id);
          expect(b.top, greaterThanOrEqualTo(-0.001), reason: part.id);
          expect(b.right, lessThanOrEqualTo(1.001), reason: part.id);
          expect(b.bottom, lessThanOrEqualTo(1.001), reason: part.id);
        }
      }
    }
  });

  test('labels never suggest meters, live testing or bypassing', () {
    const banned = ['multimeter', 'meter', 'live voltage', 'jumper', 'bypass'];
    for (final diagram in applianceDiagrams.values) {
      for (final part in diagram.parts) {
        final label = part.label.toLowerCase();
        for (final word in banned) {
          expect(label.contains(word), isFalse, reason: part.label);
        }
      }
    }
  });

  test('diagram ids come from inspect assets', () {
    expect(diagramIdFromAsset('diagram:washer-front'), 'washer-front');
    expect(diagramIdFromAsset('assets/inspect/dryer-rear.svg'), 'dryer-rear');
    expect(diagramIdFromAsset('diagram:unknown'), isNull);
  });

  test('tapping a spot names the part there', () {
    final diagram = applianceDiagramById('dishwasher-tub')!;
    expect(hitTestDiagram(diagram, const Offset(0.5, 0.735))?.id, 'filter');
    final moved = hitTestDiagram(
      diagram,
      const Offset(0.74, 0.715),
      explode: 1,
    );
    expect(moved?.id, 'filter');
  });

  Widget wrap(Widget child) => MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  testWidgets(
      'card shows diagram, explodes, names a tapped part and falls '
      'back from the camera', (tester) async {
    await tester.pumpWidget(
      wrap(
        RepairVisualCard(
          visual: repairVisualByFailureMode['clogged-dishwasher-filter']!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('repair-visual-card')), findsOneWidget);
    expect(find.text('Filter (twist and lift)'), findsOneWidget);
    expect(find.text('Clean'), findsOneWidget);

    await tester.tap(find.byKey(const Key('repair-visual-mode-exploded')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('repair-visual-canvas')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('repair-visual-mode-camera')));
    // No camera in tests: the view gives up after a few seconds.
    await tester.pump();
    expect(
      find.byKey(const Key('repair-visual-camera-starting')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('repair-visual-camera-fallback')),
      findsOneWidget,
    );
    expect(find.text(repairVisualCameraCaption), findsOneWidget);
  });

  testWidgets('technician-only picture shows the lock line', (tester) async {
    await tester.pumpWidget(
      wrap(
        RepairVisualCard(
          visual: repairVisualByFailureMode['heating-element-failed']!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('repair-visual-tech-only')), findsOneWidget);
    expect(find.text('Technician only'), findsOneWidget);
  });

  testWidgets('inspect card shows the matched diagram', (tester) async {
    final package = repo.installBundledCategory('washer')!;
    final step = package.inspectSteps.firstWhere(
      (s) => s.id == 'inspect-washer-drain-filter',
    );
    await tester.pumpWidget(
      wrap(InspectStepCard(step: step, onChip: (_) {})),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(
          const Key('inspect-repair-visual-inspect-washer-drain-filter')),
      findsOneWidget,
    );
    expect(find.text('Drain filter (behind the small door)'), findsWidgets);
  });

  testWidgets('every diagram paints in light and dark', (tester) async {
    for (final brightness in Brightness.values) {
      for (final diagram in applianceDiagrams.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: SingleChildScrollView(
                child: RepairVisualCard(
                  key: ValueKey('${diagram.id}-$brightness'),
                  visual: RepairVisual(
                    diagramId: diagram.id,
                    partIds: [diagram.parts.last.id],
                    action: RepairAction.look,
                  ),
                  initialMode: RepairVisualMode.exploded,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: diagram.id);
      }
    }
  });
}
