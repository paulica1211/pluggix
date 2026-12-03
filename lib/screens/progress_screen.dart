import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'productive_review.dart';
import 'reading_results.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final catalog = AppScope.catalog(context);
    final history = store.history;
    final modules = [
      for (final s in subjects)
        for (final l in levelsBySubject[s]!)
          for (final k in skills)
            if (catalog.isAvailable(ModuleKey(s, l, k)) && store.completedIn(ModuleKey(s, l, k)) > 0) ModuleKey(s, l, k),
    ];

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
            Semantics(header: true, child: const Text('Framsteg', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900))),
            const Text('Klara provset räknas en gång, oavsett hur många gånger du försöker.',
                style: TextStyle(color: PColors.muted)),
            const SectionTitle('Per modul'),
            if (modules.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('När du har slutfört ett provset visas det här.'),
                ),
              ),
            for (final m in modules)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(moduleLabel(m), style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Row(children: [
                        for (final p in catalog.provsets(m)) ...[
                          Expanded(child: _ProvsetCell(p)),
                          if (p != catalog.provsets(m).last) const SizedBox(width: 8),
                        ],
                      ]),
                    ]),
                  ),
                ),
              ),
            const SectionTitle('Historik'),
            if (history.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Inga avslutade övningar än.'))),
            for (final a in history)
              if (catalog.provset(a.provsetKey) case final p?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => switch (p) {
                          ReadingSet() => ReadingResultScreen(set: p, attemptId: a.id),
                          Assignment() => ProductiveReviewScreen(assignment: p, attemptId: a.id),
                        },
                      )),
                      title: Text('${moduleLabel(p.module)} · P${p.number}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(formatDate(a.submittedAt!)),
                      trailing: a.score != null
                          ? Text('${a.score!.points}/${a.score!.maxPoints}',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))
                          : const Pill('Genomförd', color: PColors.green, background: PColors.mint),
                    ),
                  ),
                ),
          ]),
        ),
      ),
    );
  }
}

class _ProvsetCell extends StatelessWidget {
  const _ProvsetCell(this.p);
  final Provset p;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final done = store.submittedFor(p.key);
    final best = store.bestScore(p.key);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: done.isEmpty ? PColors.greyLight : PColors.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        Text('P${p.number}', style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(
          best != null ? 'Bäst ${best.points}/${best.maxPoints}' : (done.isEmpty ? 'Ej klar' : 'Klar'),
          style: TextStyle(fontSize: 12, color: done.isEmpty ? PColors.muted : PColors.green),
        ),
      ]),
    );
  }
}
