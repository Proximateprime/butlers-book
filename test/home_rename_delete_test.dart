import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_butlers_book/helpers/user_facing_error.dart';
import 'package:modern_butlers_book/main.dart';
import 'package:modern_butlers_book/models/session_outcome.dart';
import 'package:modern_butlers_book/services/local_domain_store.dart';
import 'package:modern_butlers_book/ui/app_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/session_test_helpers.dart';

AppDependencies _deps({LocalDomainStore? store}) =>
    AppDependencies(clock: () => DateTime.utc(2026, 12, 7, 15), store: store);

void main() {
  test('rename keeps appliances and history and survives persist', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = LocalDomainStore(preferences: prefs);
    final deps = _deps(store: store);
    final home = deps.createHousehold('Town House');
    final dryer = deps.addDryer(name: 'Town Dryer');
    final sessionId = deps.startOrResumeSession(dryer);
    deps.endSession(
      sessionId: sessionId,
      closeKind: SessionCloseKind.fixed,
      whatFixedIt: 'Cleaned the lint filter',
    );

    final renamed = deps.renameHousehold(home.id, '  Cottage  ');
    expect(renamed.name, 'Cottage');
    expect(deps.currentHousehold?.name, 'Cottage');
    expect(deps.appliancesForCurrentHousehold().single.name, 'Town Dryer');
    expect(deps.repairHistoryForAppliance(dryer.id), hasLength(1));
    await deps.flushPersist();

    final restored = _deps(store: store);
    await restored.restore();
    expect(restored.currentHousehold?.name, 'Cottage');
    expect(restored.listHouseholds().single.id, home.id);
  });

  test('rename rejects empty names and the sample home name', () {
    final deps = _deps();
    final home = deps.createHousehold('Town House');
    expect(() => deps.renameHousehold(home.id, '   '), throwsStateError);
    expect(
      () => deps.renameHousehold(home.id, 'sample HOME'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          UserFacingCopy.sampleHomeNameReserved,
        ),
      ),
    );
    expect(deps.currentHousehold?.name, 'Town House');
  });

  test('sample home keeps its name so reset still finds it', () {
    final deps = _deps();
    deps.createHousehold('Town House');
    final sample = deps.loadSampleHome(includeOpenSession: false);
    expect(
      () => deps.renameHousehold(sample.id, 'My place'),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          UserFacingCopy.sampleHomeRenameBlocked,
        ),
      ),
    );
    expect(deps.findSampleHousehold()?.id, sample.id);
  });

  test('delete removes only that home and its data, then switches home', () {
    final deps = _deps();
    final town = deps.createHousehold('Town House');
    final townDryer = deps.addDryer(name: 'Town Dryer');
    final lake = deps.createHousehold('Lake House');
    final lakeDryer = deps.addDryer(name: 'Lake Dryer');
    final lakeSession = deps.startOrResumeSession(lakeDryer);
    deps.endSession(
      sessionId: lakeSession,
      closeKind: SessionCloseKind.fixed,
      whatFixedIt: 'Cleaned the lint filter',
    );
    deps.startOrResumeSession(lakeDryer);
    expect(deps.hasInProgressSession(lakeDryer), isTrue);

    deps.deleteHousehold(lake.id);

    expect(deps.listHouseholds().map((h) => h.id), [town.id]);
    expect(deps.currentHousehold?.id, town.id);
    expect(deps.currentMember, isNotNull);
    expect(deps.appliancesForCurrentHousehold().single.id, townDryer.id);
    expect(deps.repairHistoryForAppliance(lakeDryer.id), isEmpty);
    expect(deps.openSessionCount, 0);
  });

  test('the last home cannot be deleted', () {
    final deps = _deps();
    final only = deps.createHousehold('Town House');
    deps.addDryer(name: 'Town Dryer');
    expect(
      () => deps.deleteHousehold(only.id),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          UserFacingCopy.lastHomeDeleteBlocked,
        ),
      ),
    );
    expect(deps.appliancesForCurrentHousehold(), hasLength(1));
  });

  testWidgets('profiles sheet renames, then deletes after confirming', (
    tester,
  ) async {
    final deps = _deps();
    final town = deps.createHousehold('Town House');
    deps.createHousehold('Lake House');
    await prepareTallSurface(tester);
    await tester.pumpWidget(ModernButlerApp(dependencies: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profiles-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rename-household-button')));
    await tester.pumpAndSettle();
    expect(find.text('Lake House'), findsWidgets);
    await tester.enterText(
      find.byKey(const Key('rename-household-field')),
      'Lake Cabin',
    );
    await tester.tap(find.byKey(const Key('confirm-household-button')));
    await tester.pumpAndSettle();
    expect(deps.currentHousehold?.name, 'Lake Cabin');
    expect(find.text('Lake Cabin'), findsWidgets);

    await tester.tap(find.byKey(const Key('delete-household-button')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Lake Cabin?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(deps.listHouseholds(), hasLength(2));

    await tester.tap(find.byKey(const Key('delete-household-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-household-button')));
    await tester.pumpAndSettle();
    expect(deps.listHouseholds().single.id, town.id);
    expect(deps.currentHousehold?.id, town.id);
  });

  testWidgets('delete is hidden when only one home exists', (tester) async {
    final deps = _deps();
    deps.createHousehold('Town House');
    await prepareTallSurface(tester);
    await tester.pumpWidget(ModernButlerApp(dependencies: deps));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profiles-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rename-household-button')), findsOneWidget);
    expect(find.byKey(const Key('delete-household-button')), findsNothing);
  });
}
