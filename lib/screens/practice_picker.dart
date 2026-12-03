import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'access_sheet.dart';

const _levelHelp = {
  'lgr22_year_9': 'Grundskolans sista år (Lgr22).',
  'gy25_level_1': 'Gymnasiet och komvux. Bygger på grundskolans kunskaper.',
  'gy25_level_2': 'Gymnasiet och komvux. Bygger på nivå 1.',
  'gy25_level_3': 'Gymnasiet och komvux. Bygger på nivå 2 – den mest avancerade nivån.',
};

const _skillIcons = {
  'reading': Icons.menu_book_rounded,
  'writing': Icons.edit_note_rounded,
  'speaking': Icons.record_voice_over_outlined,
  'listening': Icons.headphones_rounded,
};

class PracticePicker extends StatelessWidget {
  const PracticePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final catalog = AppScope.catalog(context);
    final subject = store.lastSubject;
    final levels = levelsBySubject[subject]!;
    final level = levels.contains(store.lastLevel) ? store.lastLevel : levels.first;
    final skill = store.lastSkill;
    final module = ModuleKey(subject, level, skill);
    final provsets = catalog.provsets(module);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
            Semantics(header: true, child: const Text('Öva', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900))),
            const Text('Välj vad du vill öva på.', style: TextStyle(color: PColors.muted)),
            const SectionTitle('Ämne'),
            _Dropdown(
              value: subject,
              items: {for (final s in subjects) s: subjectLabels[s]!},
              onChanged: (s) => store.rememberSelection(s, levelsBySubject[s]!.first, skill),
            ),
            const SectionTitle('Nivå'),
            _Dropdown(
              value: level,
              items: {for (final l in levels) l: levelLabels[l]!},
              onChanged: (l) => store.rememberSelection(subject, l, skill),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(_levelHelp[level]!, style: const TextStyle(fontSize: 13, color: PColors.muted)),
            ),
            const SectionTitle('Färdighet'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                for (final s in skills)
                  _SkillTile(
                    skill: s,
                    selected: s == skill,
                    available: catalog.isAvailable(ModuleKey(subject, level, s)),
                    onTap: () => store.rememberSelection(subject, level, s),
                  ),
              ],
            ),
            const SectionTitle('Provset'),
            if (provsets.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    const Icon(Icons.hourglass_empty_rounded, color: PColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${skillLabels[skill]} för ${levelLabels[level]} kommer snart.',
                        style: const TextStyle(height: 1.4),
                      ),
                    ),
                  ]),
                ),
              )
            else ...[
              for (final p in provsets) Padding(padding: const EdgeInsets.only(bottom: 10), child: ProvsetTile(p)),
              if (!store.demoFullAccess) ...[
                const SizedBox(height: 6),
                Card(
                  color: PColors.light,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => showAccessSheet(context),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(children: [
                        Icon(Icons.card_giftcard_rounded, color: PColors.purple),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Provset 1 gratis',
                                style: TextStyle(fontWeight: FontWeight.w800, color: PColors.purple)),
                            SizedBox(height: 2),
                            Text('Alla provset med ett pass – full tillgång till hela biblioteket.',
                                style: TextStyle(fontSize: 13, height: 1.35)),
                          ]),
                        ),
                        Icon(Icons.chevron_right, color: PColors.purple),
                      ]),
                    ),
                  ),
                ),
              ],
            ],
          ]),
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.value, required this.items, required this.onChanged});
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        // Keyed so a changed subject resets the level field.
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: PColors.border)),
          enabledBorder:
              OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: PColors.border)),
        ),
        items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) => v == null ? null : onChanged(v),
      );
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.skill, required this.selected, required this.available, required this.onTap});
  final String skill;
  final bool selected;
  final bool available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : (available ? PColors.ink : PColors.muted);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? PColors.purple : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? PColors.purple : PColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(_skillIcons[skill], color: fg),
              const SizedBox(height: 4),
              Text(skillLabels[skill]!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
              if (!available)
                Text('Kommer snart', style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }
}

class ProvsetTile extends StatelessWidget {
  const ProvsetTile(this.p, {super.key});
  final Provset p;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final open = store.openAttempt(p.key);
    final done = store.submittedFor(p.key);
    final best = store.bestScore(p.key);
    final locked = !store.canOpen(p);
    final subtitle = switch (p) {
      Assignment(:final taskType) => taskTypeLabels[taskType] ?? '',
      ReadingSet(:final blocks) => '${blocks.length} texter · 24 frågor',
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openProvset(context, p),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done.isNotEmpty ? PColors.mint : PColors.light,
                borderRadius: BorderRadius.circular(14),
              ),
              child: done.isNotEmpty
                  ? const Icon(Icons.check_rounded, color: PColors.green)
                  : Text('${p.number}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: PColors.purple)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text('Provset ${p.number}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (p.isFree) const Pill('Gratis', color: PColors.green, background: PColors.mint),
                ]),
                const SizedBox(height: 2),
                Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.3)),
                const SizedBox(height: 4),
                Text(
                  [
                    if (subtitle.isNotEmpty) subtitle,
                    if (open != null) 'Pausad – fortsätt där du slutade',
                    if (best != null) 'Bäst: ${best.points}/${best.maxPoints}'
                    else if (done.isNotEmpty) 'Klar ${done.length} ${done.length == 1 ? 'gång' : 'gånger'}',
                  ].join(' · '),
                  style: TextStyle(fontSize: 12, color: open != null ? PColors.purple : PColors.muted),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            Icon(locked ? Icons.lock_outline_rounded : Icons.chevron_right, color: PColors.muted),
          ]),
        ),
      ),
    );
  }
}
