import 'package:app/main.dart';
import 'package:app/src/bootstrap.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/first_use/first_use_providers.dart';
import 'package:app/src/router.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_settings/monni_settings.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/fake_first_use_repository.dart';

/// Launches the app on a device that remembers [firstUse].
Future<GoRouter> _launch(
  WidgetTester tester,
  FakeFirstUseRepository firstUse,
) async {
  tester.view
    ..physicalSize = const Size(390, 1100)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = (await tester.runAsync(
    () => bootstrap(
      overrides: [
        firstUseRepositoryProvider.overrideWithValue(firstUse),
        databaseExecutorProvider.overrideWithValue(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        ),
      ],
    ),
  ))!;
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      // A new key is a new launch.
      key: UniqueKey(),
      container: container,
      child: const MonniApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container.read(routerProvider);
}

Future<void> _finishSteps(WidgetTester tester) async {
  for (final label in ['Empezar', 'Siguiente', 'Entendido']) {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }
}

void _expectFirstUse(GoRouter router) {
  expect(router.state.uri.path, firstUseRoute);
  expect(find.byType(FirstUseScreen), findsOneWidget);
  expect(find.byType(HomeScreen), findsNothing);
  expect(find.byType(MonniBottomNav), findsNothing);
}

void _expectHome(GoRouter router) {
  expect(router.state.uri.path, homeRoute);
  expect(find.byType(HomeScreen), findsOneWidget);
  expect(find.byType(FirstUseScreen), findsNothing);
}

void main() {
  setUpAll(() {
    // A second launch opens a second database on purpose.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('the first launch shows the steps and ends on Inicio; the '
      'second goes straight to Inicio', (tester) async {
    final firstUse = FakeFirstUseRepository(seen: false);
    final first = await _launch(tester, firstUse);
    _expectFirstUse(first);
    expect(firstUse.seen, isFalse);

    await _finishSteps(tester);
    _expectHome(first);
    expect(firstUse.seen, isTrue);
    expect(firstUse.writes, 1);

    _expectHome(await _launch(tester, firstUse));
  });

  testWidgets('back from Inicio leaves the app, not to the steps', (
    tester,
  ) async {
    final platformCalls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platformCalls.add(call.method);
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final router = await _launch(tester, FakeFirstUseRepository(seen: false));
    await _finishSteps(tester);
    expect(router.canPop(), isFalse);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(platformCalls, contains('SystemNavigator.pop'));
    expect(find.byType(FirstUseScreen), findsNothing);
  });

  testWidgets('closing the app midway starts again from the first step', (
    tester,
  ) async {
    final firstUse = FakeFirstUseRepository(seen: false);
    await _launch(tester, firstUse);
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(find.text('Siguiente'), findsOneWidget);

    _expectFirstUse(await _launch(tester, firstUse));
    expect(find.text('Empezar'), findsOneWidget);
  });

  testWidgets('before finishing, every route leads to the steps', (
    tester,
  ) async {
    final router = await _launch(tester, FakeFirstUseRepository(seen: false));

    for (final route in [budgetRoute, newTransactionRoute, budgetEditRoute]) {
      router.go(route);
      await tester.pumpAndSettle();
      _expectFirstUse(router);
    }
  });

  testWidgets('once seen, the steps route leads to Inicio', (tester) async {
    final router = await _launch(tester, FakeFirstUseRepository());
    router.go(budgetRoute);
    await tester.pumpAndSettle();

    router.go(firstUseRoute);
    await tester.pumpAndSettle();

    _expectHome(router);
  });

  testWidgets('if the flag cannot be read, the app opens on Inicio', (
    tester,
  ) async {
    _expectHome(
      await _launch(
        tester,
        FakeFirstUseRepository(seen: false, failsToRead: true),
      ),
    );
  });

  testWidgets('if the flag cannot be saved, the user still enters and sees '
      'the steps on the next launch', (tester) async {
    final firstUse = FakeFirstUseRepository(seen: false, failsToWrite: true);
    final router = await _launch(tester, firstUse);

    await _finishSteps(tester);
    _expectHome(router);
    expect(firstUse.writes, 1);
    expect(tester.takeException(), isNull);

    _expectFirstUse(await _launch(tester, firstUse));
  });
}
