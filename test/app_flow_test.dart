import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pluggix/content/catalog.dart';
import 'package:pluggix/main.dart';
import 'package:pluggix/state/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(Catalog, AppStore)> boot(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final loaded = await tester.runAsync(() => Future.wait([Catalog.load(), AppStore.open()]));
  final catalog = loaded![0] as Catalog;
  final store = loaded[1] as AppStore;
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PluggixApp(catalog: catalog, store: store));
  await tester.pumpAndSettle();
  return (catalog, store);
}

void main() {
  testWidgets('landing → practice picker shows SVA level 1 reading provsets', (tester) async {
    await boot(tester);
    expect(find.text('Klarar du provet?\nKlart du gör.'), findsOneWidget);
    await tester.tap(find.text('Börja öva'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Öva').last);
    await tester.pumpAndSettle();
    expect(find.text('Provset 1'), findsOneWidget);
    expect(find.text('Gratis'), findsOneWidget);
  });

  testWidgets('reading: answer, pause, resume restores the same draw and answer', (tester) async {
    final (catalog, store) = await boot(tester, {
      'onboarded': true,
      'lastSubject': 'sva',
      'lastLevel': 'gy25_level_1',
      'lastSkill': 'reading',
    });
    await tester.tap(find.text('Öva').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Provset 1'));
    await tester.pumpAndSettle();
    expect(find.text('Fråga 1 av 24'), findsOneWidget);

    final attempt = store.latestOpenAttempt!;
    final drawn = [for (final i in attempt.items) i.key];
    await tester.tap(find.text('Nästa'));
    await tester.pumpAndSettle();
    expect(find.text('Fråga 2 av 24'), findsOneWidget);

    await tester.tap(find.text('Pausa och fortsätt senare'));
    await tester.pumpAndSettle();
    expect(store.latestOpenAttempt!.status, AttemptStatus.paused);

    await tester.tap(find.text('Hem'));
    await tester.pumpAndSettle();
    expect(find.text('Din övning är pausad'), findsOneWidget);
    await tester.tap(find.text('Din övning är pausad'));
    await tester.pumpAndSettle();
    expect(find.text('Fråga 2 av 24'), findsOneWidget);
    expect([for (final i in store.latestOpenAttempt!.items) i.key], drawn);
  });

  testWidgets('reading: submitting blank gives 24 unanswered and a result screen', (tester) async {
    final (catalog, store) = await boot(tester, {'onboarded': true, 'lastLevel': 'gy25_level_2'});
    await tester.tap(find.text('Öva').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Provset 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Översikt över frågor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('24'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lämna in'));
    await tester.pumpAndSettle();
    expect(find.textContaining('24 obesvarade'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Lämna in')));
    await tester.pumpAndSettle();
    expect(find.text('Så gick det'), findsOneWidget);
    final s = store.history.single.score!;
    expect([s.correct, s.incorrect, s.unanswered], [0, 0, 24]);
  });

  testWidgets('P002 is locked without a pass', (tester) async {
    await boot(tester, {'onboarded': true});
    await tester.tap(find.text('Öva').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Provset 2'), 200, scrollable: find.byType(Scrollable).at(1));
    await tester.tap(find.text('Provset 2'));
    await tester.pumpAndSettle();
    expect(find.text('Alla provset med ett pass'), findsOneWidget);
  });

  testWidgets('speaking museum task: rehearse, tick, finish with no microphone or score', (tester) async {
    final (_, store) = await boot(tester, {
      'onboarded': true,
      'demoFullAccess': true,
      'lastLevel': 'gy25_level_3',
      'lastSkill': 'speaking',
    });
    await tester.tap(find.text('Öva').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Provset 3'), 200, scrollable: find.byType(Scrollable).at(1));
    await tester.tap(find.text('Provset 3'));
    await tester.pumpAndSettle();
    expect(find.text('Vad tar frågan för givet?'), findsOneWidget);

    await tester.tap(find.text('Öva').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jag har övat högt'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Granska (0/8)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(store.latestOpenAttempt!.checked, {'C001'});
    expect(find.text('Granska (1/8)'), findsOneWidget);

    await tester.tap(find.text('Avsluta övningen'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Avsluta')));
    await tester.pumpAndSettle();
    expect(find.text('Genomförd!'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kommenterat exempel'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Kommenterat exempel'), findsOneWidget);
    final done = store.history.single;
    expect(done.score, isNull);
    expect(done.checked.length, 1);
  });
}
