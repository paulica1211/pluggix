import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pluggix/content/catalog.dart';

List<Assignment> load(String file) {
  final data = jsonDecode(File('assets/content/$file').readAsStringSync());
  final key = ModuleKey(data['subject'], data['level'], data['skill']);
  return [for (final p in data['provsets']) Assignment.fromJson(key, p)];
}

void main() {
  test('museum fixture: SVA 3 speaking imports 9 blocks, 5 materials, 24 checks, 24 annotations', () {
    final sets = load('sva_gy25_level_3_speaking.json');
    expect(sets.length, 3); // × 3 blocks each
    expect(sets.fold<int>(0, (n, s) => n + s.materials.length), 5);
    expect(sets.fold<int>(0, (n, s) => n + s.checklist.length), 24);
    expect(sets.fold<int>(0, (n, s) => n + s.annotations.length), 24);

    final p3 = sets.firstWhere((s) => s.testId == 'P003');
    expect(p3.title, 'Vad tar frågan för givet?');
    expect(p3.taskType, 'discussion');
    expect(p3.materials.length, 1);
    expect(p3.annotations.map((a) => a.id), ['A001', 'A002', 'A003', 'A004', 'A005', 'A006', 'A007', 'A008']);
    expect(p3.annotations[5].anchor, startsWith('Så reagerade jag när jag hörde din fråga.'));
  });

  test('every annotation anchor occurs exactly once, in reading order', () {
    for (final f in Directory('assets/content').listSync().whereType<File>()) {
      if (!f.path.endsWith('_writing.json') && !f.path.endsWith('_speaking.json')) continue;
      for (final a in load(f.uri.pathSegments.last)) {
        var cursor = 0;
        for (final ann in a.annotations) {
          final at = a.modelContent.indexOf(ann.anchor);
          expect(at, greaterThanOrEqualTo(cursor), reason: '${a.key}/${ann.id}');
          expect(a.modelContent.indexOf(ann.anchor, at + 1), -1, reason: '${a.key}/${ann.id} is ambiguous');
          cursor = at;
        }
      }
    }
  });

  test('source-free Åk 9 column and two-source SVA 3 PM', () {
    final column = load('sva_lgr22_year_9_writing.json').firstWhere((s) => s.testId == 'P001');
    expect(column.taskType, 'column');
    expect(column.materials, isEmpty);
    final pm = load('sva_gy25_level_3_writing.json').firstWhere((s) => s.testId == 'P001');
    expect(pm.title, 'Du eller ni? Tilltal i förändring');
    expect(pm.materials.length, 2);
  });
}
