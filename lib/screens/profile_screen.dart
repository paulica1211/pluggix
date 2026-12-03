import 'package:flutter/material.dart';

import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
            Semantics(header: true, child: const Text('Profil', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900))),
            const SizedBox(height: 14),
            const Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: PColors.light, child: Icon(Icons.person_outline, color: PColors.purple)),
                title: Text('Gäst', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('Dina resultat sparas på den här enheten. Inloggning kommer snart.'),
              ),
            ),
            const SectionTitle('Inställningar'),
            Card(
              child: Column(children: [
                SwitchListTile(
                  value: store.streakEnabled,
                  onChanged: (v) => store.streakEnabled = v,
                  title: const Text('Visa streak'),
                  subtitle: const Text('Räknar dagar i rad som du slutför ett provset.'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: store.demoFullAccess,
                  onChanged: (v) => store.demoFullAccess = v,
                  title: const Text('Testläge: full tillgång'),
                  subtitle: const Text('Låser upp provset 2 och 3 för test tills köp finns.'),
                ),
              ]),
            ),
            const SectionTitle('Om Pluggix'),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Pluggix är en fristående övningstjänst och är inte kopplad till Skolverket. '
                  'Övningarna är skrivna av Pluggix. Procent och poäng i appen är övningsresultat, '
                  'inte betyg. Skriftlig och muntlig produktion bedöms inte automatiskt – du granskar själv '
                  'med checklistan och jämför med ett kommenterat exempel.',
                  style: TextStyle(height: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: PColors.red),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Radera all data?'),
                    content: const Text('Alla försök, utkast och resultat på den här enheten tas bort.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Avbryt')),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: PColors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Radera'),
                      ),
                    ],
                  ),
                );
                if (ok == true) await store.resetAll();
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Radera all data'),
            ),
            const SizedBox(height: 24),
            const Center(child: PluggixLogo(size: 18, color: PColors.muted)),
            const SizedBox(height: 4),
            const Center(
              child: Text('Klarar du provet? Klart du gör.', style: TextStyle(color: PColors.muted, fontSize: 12)),
            ),
          ]),
        ),
      ),
    );
  }
}
