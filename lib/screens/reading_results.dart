import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../main.dart';
import '../reading/engine.dart';
import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'reading_screen.dart';

class ReadingResultScreen extends StatelessWidget {
  const ReadingResultScreen({super.key, required this.set, required this.attemptId, this.previousBest});
  final ReadingSet set;
  final String attemptId;

  /// Best score before this attempt; null when opened from history.
  final ReadingScore? previousBest;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.store(context);
    final attempt = store.attempt(attemptId)!;
    final s = attempt.score!;
    final improved = previousBest != null && s.ratio > previousBest!.ratio;
    final first = previousBest == null && store.submittedFor(set.key).length == 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Så gick det')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 32), children: [
              Text('${moduleLabel(set.module)} · Provset ${set.number}',
                  textAlign: TextAlign.center, style: const TextStyle(color: PColors.muted)),
              const SizedBox(height: 16),
              Center(child: ResultRing(correct: s.correct, incorrect: s.incorrect, unanswered: s.unanswered)),
              const SizedBox(height: 10),
              Text('${s.points} av ${s.maxPoints} poäng',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(children: [
                StatBox(label: '✓ Rätt', value: '${s.correct}', color: PColors.green, background: PColors.mint),
                const SizedBox(width: 10),
                StatBox(label: '✕ Fel', value: '${s.incorrect}', color: PColors.red, background: PColors.redLight),
                const SizedBox(width: 10),
                StatBox(label: '○ Ej besvarad', value: '${s.unanswered}', color: PColors.grey, background: PColors.greyLight),
              ]),
              if (improved || first) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: PColors.light, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    improved
                        ? '🏆 Nytt personbästa! Tidigare ${previousBest!.points}/${previousBest!.maxPoints} · nu ${s.points}/${s.maxPoints}'
                        : '🎉 Bra jobbat! Ditt första resultat på det här provsetet är sparat.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text('Aktiv tid: ${formatDuration(attempt.activeMs)} · Resultatet är ett övningsresultat i Pluggix.',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: PColors.muted)),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () => openProvset(context, set, fresh: true, replace: true),
                icon: const Text('Försök igen'),
                label: const Icon(Icons.refresh),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  MainShell.switchTab(context, 2);
                },
                icon: const Icon(Icons.bar_chart_rounded),
                label: const Text('Till mina framsteg'),
              ),
              const SectionTitle('Frågor och svar'),
              for (final (bi, block) in set.blocks.indexed) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Row(children: [
                    Expanded(
                      child: Text('Text ${bi + 1}: ${block.title}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    TextButton(
                      onPressed: () => showPassage(context, block, bi, set.blocks.length),
                      child: const Text('Läs texten'),
                    ),
                  ]),
                ),
                for (final (i, item) in attempt.items.indexed)
                  if (item.textId == block.textId)
                    _ReviewTile(number: i + 1, question: block.question(item.questionId), answer: attempt.responses[item.key]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.number, required this.question, required this.answer});
  final int number;
  final Question question;
  final String? answer;

  @override
  Widget build(BuildContext context) {
    final outcome = grade(question, answer);
    final (color, bg, label, icon) = switch (outcome) {
      Outcome.correct => (PColors.green, PColors.mint, 'Rätt', Icons.check_circle),
      Outcome.incorrect => (PColors.red, PColors.redLight, 'Fel', Icons.cancel),
      Outcome.unanswered => (PColors.grey, PColors.greyLight, 'Ej besvarad', Icons.radio_button_unchecked),
    };
    final given = answer == null || answer!.isEmpty
        ? '—'
        : question.isMultipleChoice
            ? question.optionById(answer!).text
            : answer!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: color, width: 5)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Fråga $number', style: const TextStyle(color: PColors.muted, fontWeight: FontWeight.w600)),
            const Spacer(),
            Pill(label, color: color, background: bg, icon: icon),
          ]),
          const SizedBox(height: 6),
          Text(question.prompt, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35)),
          const SizedBox(height: 10),
          _line('Ditt svar', given, outcome == Outcome.correct ? PColors.green : PColors.ink),
          if (outcome != Outcome.correct) ...[
            const SizedBox(height: 4),
            _line('Rätt svar', question.correctAnswerText, PColors.green),
          ],
        ]),
      ),
    );
  }

  Widget _line(String label, String value, Color color) => Text.rich(TextSpan(children: [
        TextSpan(text: '$label: ', style: const TextStyle(color: PColors.muted)),
        TextSpan(text: value, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ]));
}
