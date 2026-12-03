import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../main.dart';
import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// After hand-in: own work, self-review and the annotated example.
/// Deliberately shows no score or grade.
class ProductiveReviewScreen extends StatelessWidget {
  const ProductiveReviewScreen({super.key, required this.assignment, required this.attemptId});
  final Assignment assignment;
  final String attemptId;

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final attempt = AppScope.store(context).attempt(attemptId)!;
    final ownText = a.isWriting ? attempt.draft : attempt.notes;

    return Scaffold(
      appBar: AppBar(title: Text(a.isWriting ? 'Din text och exemplet' : 'Övningen är klar')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: PColors.mint, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  const Icon(Icons.check_circle, color: PColors.green, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.isWriting ? 'Inlämnad!' : 'Genomförd!',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text('${a.title} · Provset ${a.number}', style: const TextStyle(height: 1.3)),
                      const SizedBox(height: 4),
                      Text(
                        'Du har gått igenom ${attempt.checked.length} av ${a.checklist.length} punkter'
                        '${a.isWriting ? '' : ' · övat ${attempt.rehearsals} ${attempt.rehearsals == 1 ? 'gång' : 'gånger'}'}'
                        ' · ${formatDuration(attempt.activeMs)}',
                        style: const TextStyle(fontSize: 13, color: PColors.muted),
                      ),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => openProvset(context, a, fresh: true, replace: true),
                icon: const Text('Försök igen'),
                label: const Icon(Icons.refresh),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      MainShell.switchTab(context, 1);
                    },
                    child: const Text('Välj nytt provset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      MainShell.switchTab(context, 2);
                    },
                    child: const Text('Mina framsteg'),
                  ),
                ),
              ]),
              if (ownText.trim().isNotEmpty) ...[
                SectionTitle(a.isWriting ? 'Din text' : 'Dina stödord',
                    trailing: a.isWriting
                        ? Text('${RegExp(r'\S+').allMatches(ownText).length} ord',
                            style: const TextStyle(color: PColors.muted))
                        : null),
                Card(child: Padding(padding: const EdgeInsets.all(16), child: BodyText(ownText))),
              ],
              const SectionTitle('Din självgranskning'),
              Card(
                child: Column(children: [
                  for (final item in a.checklist)
                    ListTile(
                      leading: Icon(
                        attempt.checked.contains(item.id) ? Icons.check_box : Icons.check_box_outline_blank,
                        color: attempt.checked.contains(item.id) ? PColors.purple : PColors.muted,
                      ),
                      title: Text(item.label, style: const TextStyle(fontSize: 14, height: 1.4)),
                    ),
                ]),
              ),
              const SectionTitle('Kommenterat exempel'),
              const Text('Exemplet visar ett sätt att lösa uppgiften – inte det enda rätta svaret. '
                  'Jämför med din egen version: vad vill du pröva nästa gång?',
                  style: TextStyle(color: PColors.muted, height: 1.4)),
              const SizedBox(height: 12),
              AnnotatedModel(assignment: a),
              if (a.materials.isNotEmpty) ...[
                const SectionTitle('Material'),
                for (final m in a.materials)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: MaterialCard(m)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
