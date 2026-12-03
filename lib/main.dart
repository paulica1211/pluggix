import 'package:flutter/material.dart';

import 'content/catalog.dart';
import 'screens/home_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/practice_picker.dart';
import 'screens/profile_screen.dart';
import 'screens/progress_screen.dart';
import 'state/scope.dart';
import 'state/store.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([Catalog.load(), AppStore.open()]);
  runApp(PluggixApp(catalog: results[0] as Catalog, store: results[1] as AppStore));
}

class PluggixApp extends StatelessWidget {
  const PluggixApp({super.key, required this.catalog, required this.store});
  final Catalog catalog;
  final AppStore store;

  @override
  Widget build(BuildContext context) => AppScope(
        catalog: catalog,
        store: store,
        child: MaterialApp(
          title: 'Pluggix',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const RootGate(),
        ),
      );
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) =>
      AppScope.store(context).onboarded ? const MainShell() : const LandingScreen();
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static void switchTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_MainShellState>()?.select(index);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _index, children: const [
          HomeScreen(),
          PracticePicker(),
          ProgressScreen(),
          ProfileScreen(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: select,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Hem'),
            NavigationDestination(icon: Icon(Icons.format_list_bulleted), label: 'Öva'),
            NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Framsteg'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      );
}
