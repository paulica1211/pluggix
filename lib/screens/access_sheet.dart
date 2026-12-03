import 'package:flutter/material.dart';

import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Transparent pass explanation for a locked provset. Prices and duration are
/// still proposals (D16), and checkout is not built, so none are shown.
void showAccessSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Pill('Full tillgång', icon: Icons.lock_open_rounded),
          const SizedBox(height: 12),
          const Text('Alla provset med ett pass',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text(
            'Provset 1 är gratis i varje modul. Med ett pass får du tillgång till alla provset under passets giltighetstid.',
            style: TextStyle(fontSize: 15, height: 1.45, color: PColors.muted),
          ),
          const SizedBox(height: 16),
          for (final (title, body) in const [
            ('Ett ämne', 'Alla provset i det ämne du väljer.'),
            ('Alla ämnen', 'Alla provset i alla ämnen.'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined, color: PColors.purple),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(body),
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Text(
            '• Engångsköp – ingen prenumeration som förnyas.\n'
            '• Obegränsat antal försök under giltighetstiden.\n'
            '• Dina resultat finns kvar även när passet har gått ut.',
            style: TextStyle(height: 1.6),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: null, child: const Text('Köp kommer snart')),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text('Pris och giltighetstid visas här när köp öppnar.',
                style: TextStyle(fontSize: 12, color: PColors.muted)),
          ),
        ]),
      ),
    ),
  );
}
