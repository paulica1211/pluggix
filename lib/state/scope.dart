import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../screens/access_sheet.dart';
import '../screens/productive_screen.dart';
import '../screens/reading_screen.dart';
import 'store.dart';

class AppScope extends InheritedNotifier<AppStore> {
  const AppScope({super.key, required Catalog catalog, required AppStore store, required super.child})
      : _catalog = catalog,
        super(notifier: store);

  final Catalog _catalog;

  static AppScope _of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  static AppStore store(BuildContext context) => _of(context).notifier!;
  static Catalog catalog(BuildContext context) => _of(context)._catalog;
}

/// Opens a provset: resumes its unfinished attempt, otherwise starts a new one.
/// The skill decides the screen before any draw or scorer runs.
Future<void> openProvset(BuildContext context, Provset p, {bool fresh = false, bool replace = false}) async {
  final store = AppScope.store(context);
  if (!store.canOpen(p)) {
    showAccessSheet(context);
    return;
  }
  var attempt = fresh ? null : store.openAttempt(p.key);
  attempt ??= store.start(p);
  await openAttempt(context, attempt, p, replace: replace);
}

Future<void> openAttempt(BuildContext context, Attempt attempt, Provset p, {bool replace = false}) {
  final route = MaterialPageRoute<void>(
    builder: (_) => switch (p) {
      ReadingSet() => ReadingScreen(set: p, attemptId: attempt.id),
      Assignment() => ProductiveScreen(assignment: p, attemptId: attempt.id),
    },
  );
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}
