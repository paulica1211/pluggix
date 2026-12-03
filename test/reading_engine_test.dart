import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pluggix/content/catalog.dart';
import 'package:pluggix/reading/engine.dart';

List<ReadingSet> loadReading(String file) {
  final data = jsonDecode(File('assets/content/$file').readAsStringSync());
  final key = ModuleKey(data['subject'], data['level'], data['skill']);
  return [
    for (final p in data['provsets'])
      ReadingSet(key, p['testId'], p['title'], [for (final b in p['blocks']) Passage.fromJson(b)]),
  ];
}

void main() {
  final modules = {
    for (final f in [
      'sva_gy25_level_1_reading.json',
      'sva_gy25_level_2_reading.json',
      'sva_gy25_level_3_reading.json',
      'spanska_lgr22_year_9_reading.json',
    ])
      f: loadReading(f),
  };

  test('every SVA 2 block has exactly 704 valid draws (audit figure)', () {
    for (final set in modules['sva_gy25_level_2_reading.json']!) {
      for (final block in set.blocks) {
        expect(validDraws(block).length, 704, reason: '${set.testId}/${block.textId}');
      }
    }
  });

  test('A01: a new attempt has 8 valid questions per block, 24 in total', () {
    final rng = Random(1);
    for (final sets in modules.values) {
      for (final set in sets) {
        for (var run = 0; run < 50; run++) {
          final items = drawAttempt(set, rng);
          expect(items.length, 24);
          for (final block in set.blocks) {
            final drawn = [for (final i in items) if (i.textId == block.textId) block.question(i.questionId)];
            expect(isValidDraw(drawn), isTrue);
          }
        }
      }
    }
  });

  test('two NONE questions may appear together', () {
    final block = modules['sva_gy25_level_1_reading.json']!.first.blocks.first;
    final none = [for (final (i, q) in block.questions.indexed) if (q.exclusionGroup == 'NONE') i];
    expect(none.length, greaterThanOrEqualTo(2));
    expect(validDraws(block).any((d) => none.every(d.contains)), isTrue);
  });

  test('option shuffle never changes correct-answer identity', () {
    final set = modules['sva_gy25_level_1_reading.json']!.first;
    final rng = Random(7);
    for (var run = 0; run < 30; run++) {
      for (final item in drawAttempt(set, rng)) {
        final q = set.block(item.textId).question(item.questionId);
        if (!q.isMultipleChoice) continue;
        expect(item.optionOrder.toSet(), {'a', 'b', 'c', 'd'});
        expect(grade(q, q.correctOptionId), Outcome.correct);
      }
    }
  });

  test('SVA 1 P001 Q001 is keyed to the misunderstanding option', () {
    final q = modules['sva_gy25_level_1_reading.json']!.first.block('T001').question('Q001');
    expect(q.correctAnswerText, 'För att minska risken för missförstånd');
  });

  test('A03/A04: last answer is scored; blanks are a separate category', () {
    final set = modules['sva_gy25_level_2_reading.json']!.first;
    final items = drawAttempt(set, Random(3));
    String right(Question q) => q.isMultipleChoice ? q.correctOptionId! : q.acceptedAnswers.first;
    String wrong(Question q) =>
        q.isMultipleChoice ? q.options.firstWhere((o) => o.id != q.correctOptionId).id : 'fel svar 999';

    final responses = <String, String>{};
    for (final (i, item) in items.indexed) {
      final q = set.block(item.textId).question(item.questionId);
      if (i < 17) responses[item.key] = right(q);
      if (i >= 17 && i < 22) responses[item.key] = wrong(q);
    }
    // Change the first answer from wrong to right: the latest answer counts.
    final q0 = set.block(items[0].textId).question(items[0].questionId);
    responses[items[0].key] = wrong(q0);
    responses[items[0].key] = right(q0);

    final s = score(set, items, responses);
    expect([s.correct, s.incorrect, s.unanswered, s.points, s.maxPoints], [17, 5, 2, 17, 24]);
    expect(s.total, 24);
  });

  test('text and number answers are normalised deterministically', () {
    Question q(String type, String key) => Question.fromJson({
          'id': 'Q', 'type': type, 'part': 'intro', 'exclusionGroup': 'NONE', 'prompt': '', 'points': 1,
          'acceptedAnswers': key.split(' / '),
        });
    expect(grade(q('fill_in_blank', 'köksbordet'), '  Köksbordet '), Outcome.correct);
    expect(grade(q('fill_in_blank', 'estudiante / alumno'), 'alumno'), Outcome.correct);
    expect(grade(q('fill_in_blank', 'OCR'), 'ocr.'), Outcome.correct);
    expect(grade(q('fill_in_blank', 'OCR'), 'PDF'), Outcome.incorrect);
    expect(grade(q('number_answer', '1906'), ' 1906 '), Outcome.correct);
    expect(grade(q('number_answer', '350'), '3 50'), Outcome.correct);
    expect(grade(q('number_answer', '350'), '35'), Outcome.incorrect);
    expect(grade(q('number_answer', '350'), '   '), Outcome.unanswered);
  });
}
