import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../main.dart';
import '../state/scope.dart';
import '../state/store.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final catalog = AppScope.catalog(context);
    final open = store.latestOpenAttempt;
    final openSet = open == null ? null : catalog.provset(open.provsetKey);
    final earned = store.earnedBadges;
    final readingScores = [for (final a in store.history) if (a.score != null) a.score!];
    final best = readingScores.isEmpty ? null : readingScores.reduce((a, b) => a.ratio >= b.ratio ? a : b);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 32), children: [
            const Row(children: [PluggixLogo(size: 24), Spacer()]),
            const SizedBox(height: 18),
            const Text('Hej! 👋', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            const Text('Kul att du pluggar med Pluggix.', style: TextStyle(color: PColors.muted, fontSize: 16)),
            const SizedBox(height: 18),
            if (open != null && openSet != null)
              _ContinueCard(attempt: open, provset: openSet)
            else
              Card(
                color: PColors.light,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Redo att börja?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Provset 1 är gratis i varje modul.', style: TextStyle(color: PColors.muted)),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => MainShell.switchTab(context, 1),
                      icon: const Text('Börja öva'),
                      label: const Icon(Icons.arrow_forward),
                    ),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
            Row(children: [
              _StatCard(
                icon: Icons.task_alt_rounded,
                value: '${store.completedProvsets.length}',
                label: 'av ${catalog.totalProvsets} provset klara',
              ),
              const SizedBox(width: 10),
              _StatCard(
                icon: Icons.star_rounded,
                value: best == null ? '–' : '${best.percent} %',
                label: 'bästa läsresultat',
              ),
              if (store.streakEnabled) ...[
                const SizedBox(width: 10),
                _StatCard(
                  icon: Icons.local_fire_department_rounded,
                  value: '${store.streak}',
                  label: store.streak == 1 ? 'dag i rad' : 'dagar i rad',
                ),
              ],
            ]),
            SectionTitle('Dina utmärkelser',
                trailing: Text('${earned.length} av ${badges.length}', style: const TextStyle(color: PColors.muted))),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: badges.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => BadgeChip(badge: badges[i], earned: earned.contains(badges[i].id)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.attempt, required this.provset});
  final Attempt attempt;
  final Provset provset;

  @override
  Widget build(BuildContext context) {
    final detail = switch (provset) {
      ReadingSet() => 'Fråga ${attempt.position + 1} av ${attempt.items.length}',
      Assignment() => provset.title,
    };
    return Card(
      color: PColors.deep,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openAttempt(context, attempt, provset),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: PColors.purple,
              child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  attempt.status.name == 'paused' ? 'Din övning är pausad' : 'Fortsätt där du slutade',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text('${moduleLabel(provset.module)} · Provset ${provset.number}',
                    style: const TextStyle(color: Color(0xFFD9CCF2), fontSize: 13)),
                Text(detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFD9CCF2), fontSize: 13)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: PColors.purple),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              Text(label, style: const TextStyle(fontSize: 12, color: PColors.muted)),
            ]),
          ),
        ),
      );
}

class BadgeChip extends StatelessWidget {
  const BadgeChip({super.key, required this.badge, required this.earned});
  final Achievement badge;
  final bool earned;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: badge.description,
        child: Semantics(
          label: '${badge.title}. ${earned ? 'Uppnådd' : 'Inte uppnådd än'}. ${badge.description}',
          child: ExcludeSemantics(
            child: SizedBox(
              width: 84,
              child: Column(children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: earned ? PColors.light : PColors.greyLight,
                    shape: BoxShape.circle,
                  ),
                  child: earned
                      ? Text(badge.icon, style: const TextStyle(fontSize: 28))
                      : const Icon(Icons.lock_outline_rounded, color: PColors.grey),
                ),
                const SizedBox(height: 6),
                Text(badge.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(fontSize: 11, color: earned ? PColors.ink : PColors.muted, height: 1.2)),
              ]),
            ),
          ),
        ),
      );
}
