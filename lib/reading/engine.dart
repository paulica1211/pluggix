import 'dart:math';

import '../content/catalog.dart';

/// Allowed intro/middle/end distributions for an 8-question draw.
const allowedQuotas = {'3/3/2', '3/2/3', '2/3/3'};

const questionsPerBlock = 8;

bool isValidDraw(List<Question> draw) {
  if (draw.length != questionsPerBlock || draw.map((q) => q.id).toSet().length != questionsPerBlock) {
    return false;
  }
  int count(String part) => draw.where((q) => q.part == part).length;
  if (!allowedQuotas.contains('${count('intro')}/${count('middle')}/${count('end')}')) return false;
  // "NONE" is a sentinel for unrestricted questions, not a shared group.
  final groups = [
    for (final q in draw)
      if (q.exclusionGroup.isNotEmpty && q.exclusionGroup != 'NONE') q.exclusionGroup,
  ];
  return groups.length == groups.toSet().length;
}

final _validDrawCache = <Passage, List<List<int>>>{};

/// Every valid draw for a passage, as index lists into [Passage.questions].
List<List<int>> validDraws(Passage passage) => _validDrawCache.putIfAbsent(passage, () {
      final qs = passage.questions;
      final result = <List<int>>[];
      void walk(int start, List<int> picked) {
        if (picked.length == questionsPerBlock) {
          if (isValidDraw([for (final i in picked) qs[i]])) result.add(List.of(picked));
          return;
        }
        for (var i = start; i <= qs.length - (questionsPerBlock - picked.length); i++) {
          picked.add(i);
          walk(i + 1, picked);
          picked.removeLast();
        }
      }

      walk(0, []);
      return result;
    });

/// One drawn question with its persisted option order.
class DrawnItem {
  DrawnItem(this.textId, this.questionId, this.optionOrder);

  DrawnItem.fromJson(Map<String, dynamic> j)
      : textId = j['t'],
        questionId = j['q'],
        optionOrder = List<String>.from(j['o']);

  final String textId;
  final String questionId;
  final List<String> optionOrder;

  String get key => '$textId/$questionId';

  Map<String, dynamic> toJson() => {'t': textId, 'q': questionId, 'o': optionOrder};
}

/// Uniformly picks one valid draw per block, keeping authored question order
/// within a block, and shuffles multiple-choice options.
List<DrawnItem> drawAttempt(ReadingSet set, Random rng) {
  final items = <DrawnItem>[];
  for (final passage in set.blocks) {
    final draws = validDraws(passage);
    final pick = draws[rng.nextInt(draws.length)];
    for (final i in pick) {
      final q = passage.questions[i];
      final order = [for (final o in q.options) o.id]..shuffle(rng);
      items.add(DrawnItem(passage.textId, q.id, order));
    }
  }
  return items;
}

enum Outcome { correct, incorrect, unanswered }

String _normalizeText(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'[.!?]+$'), '');

num? _parseNumber(String s) => num.tryParse(s.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));

Outcome grade(Question q, String? answer) {
  if (answer == null || answer.trim().isEmpty) return Outcome.unanswered;
  bool ok;
  switch (q.type) {
    case 'multiple_choice':
      ok = answer == q.correctOptionId;
    case 'number_answer':
      final given = _parseNumber(answer);
      ok = q.acceptedAnswers.any((a) {
        final expected = _parseNumber(a);
        return expected != null && given != null ? expected == given : _normalizeText(a) == _normalizeText(answer);
      });
    default:
      ok = q.acceptedAnswers.any((a) => _normalizeText(a) == _normalizeText(answer));
  }
  return ok ? Outcome.correct : Outcome.incorrect;
}

class ReadingScore {
  const ReadingScore(this.correct, this.incorrect, this.unanswered, this.points, this.maxPoints);

  ReadingScore.fromJson(Map<String, dynamic> j)
      : correct = j['correct'],
        incorrect = j['incorrect'],
        unanswered = j['unanswered'],
        points = j['points'],
        maxPoints = j['maxPoints'];

  final int correct;
  final int incorrect;
  final int unanswered;
  final int points;
  final int maxPoints;

  int get total => correct + incorrect + unanswered;
  double get ratio => maxPoints == 0 ? 0 : points / maxPoints;
  int get percent => (ratio * 100).round();

  Map<String, dynamic> toJson() => {
        'correct': correct,
        'incorrect': incorrect,
        'unanswered': unanswered,
        'points': points,
        'maxPoints': maxPoints,
      };
}

ReadingScore score(ReadingSet set, List<DrawnItem> items, Map<String, String> responses) {
  var c = 0, i = 0, u = 0, points = 0, max = 0;
  for (final item in items) {
    final q = set.block(item.textId).question(item.questionId);
    max += q.points;
    switch (grade(q, responses[item.key])) {
      case Outcome.correct:
        c++;
        points += q.points;
      case Outcome.incorrect:
        i++;
      case Outcome.unanswered:
        u++;
    }
  }
  return ReadingScore(c, i, u, points, max);
}
