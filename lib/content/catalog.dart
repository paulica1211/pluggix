import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// subject / level / skill — the scope that makes a test_id like P001 unique.
class ModuleKey {
  const ModuleKey(this.subject, this.level, this.skill);

  factory ModuleKey.parse(String id) {
    final p = id.split('/');
    return ModuleKey(p[0], p[1], p[2]);
  }

  final String subject;
  final String level;
  final String skill;

  String get id => '$subject/$level/$skill';

  @override
  bool operator ==(Object other) => other is ModuleKey && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// ---------------------------------------------------------------- reading

class Option {
  Option(this.id, this.text);
  final String id;
  final String text;
}

class Question {
  Question.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        type = j['type'],
        part = j['part'],
        exclusionGroup = j['exclusionGroup'],
        prompt = j['prompt'],
        points = j['points'],
        options = [for (final o in (j['options'] as List? ?? [])) Option(o['id'], o['text'])],
        correctOptionId = j['correctOptionId'],
        acceptedAnswers = List<String>.from(j['acceptedAnswers'] ?? const []);

  final String id;
  final String type; // multiple_choice | fill_in_blank | number_answer
  final String part; // intro | middle | end
  final String exclusionGroup;
  final String prompt;
  final int points;
  final List<Option> options;
  final String? correctOptionId;
  final List<String> acceptedAnswers;

  bool get isMultipleChoice => type == 'multiple_choice';

  Option optionById(String id) => options.firstWhere((o) => o.id == id);

  String get correctAnswerText =>
      isMultipleChoice ? optionById(correctOptionId!).text : acceptedAnswers.join(' / ');
}

class Passage {
  Passage.fromJson(Map<String, dynamic> j)
      : textId = j['textId'],
        blockId = j['blockId'],
        title = j['title'],
        instructions = j['instructions'] ?? '',
        content = j['content'],
        citation = j['sourceCitation'] ?? '',
        questions = [for (final q in j['questions']) Question.fromJson(q)];

  final String textId;
  final String blockId;
  final String title;
  final String instructions;
  final String content;
  final String citation;
  final List<Question> questions;

  Question question(String id) => questions.firstWhere((q) => q.id == id);
}

// ------------------------------------------------------ writing / speaking

class SourceMaterial {
  SourceMaterial.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'],
        content = j['content'],
        citation = j['citation'] ?? '';
  final String id;
  final String title;
  final String content;
  final String citation;
}

class ChecklistItem {
  ChecklistItem(this.id, this.label);
  final String id;
  final String label;
}

class Annotation {
  Annotation.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        anchor = j['anchor'],
        label = j['label'],
        explanation = j['explanation'];
  final String id;
  final String anchor;
  final String label;
  final String explanation;
}

// ------------------------------------------------------------- provsets

sealed class Provset {
  Provset(this.module, this.testId, this.title);
  final ModuleKey module;
  final String testId;
  final String title;

  int get number => int.parse(testId.substring(1));
  bool get isFree => testId == 'P001';
  String get key => '${module.id}/$testId';
}

class ReadingSet extends Provset {
  ReadingSet(super.module, super.testId, super.title, this.blocks);
  final List<Passage> blocks;

  Passage block(String textId) => blocks.firstWhere((b) => b.textId == textId);
}

class Assignment extends Provset {
  Assignment.fromJson(ModuleKey module, Map<String, dynamic> j)
      : taskType = j['taskType'] ?? '',
        instructionContent = j['instruction']['content'],
        materials = [for (final m in j['materials']) SourceMaterial.fromJson(m)],
        checklistTitle = j['checklist']['title'],
        checklistIntro = j['checklist']['intro'] ?? '',
        checklist = [
          for (final c in j['checklist']['items']) ChecklistItem(c['id'], c['label']),
        ],
        modelTitle = j['model']['title'],
        modelContent = j['model']['content'],
        annotations = [for (final a in j['model']['annotations']) Annotation.fromJson(a)],
        super(module, j['testId'], j['title']);

  final String taskType;
  final String instructionContent;
  final List<SourceMaterial> materials;
  final String checklistTitle;
  final String checklistIntro;
  final List<ChecklistItem> checklist;
  final String modelTitle;
  final String modelContent;
  final List<Annotation> annotations;

  bool get isWriting => module.skill == 'writing';
}

class Catalog {
  Catalog._(this._sets);

  final Map<ModuleKey, List<Provset>> _sets;

  static Future<Catalog> load() async {
    final index = jsonDecode(await rootBundle.loadString('assets/content/index.json')) as List;
    final sets = <ModuleKey, List<Provset>>{};
    for (final entry in index) {
      final data = jsonDecode(await rootBundle.loadString('assets/content/${entry['file']}'));
      final key = ModuleKey(data['subject'], data['level'], data['skill']);
      sets[key] = [
        for (final p in data['provsets'])
          if (key.skill == 'reading')
            ReadingSet(key, p['testId'], p['title'], [for (final b in p['blocks']) Passage.fromJson(b)])
          else
            Assignment.fromJson(key, p),
      ];
    }
    return Catalog._(sets);
  }

  bool isAvailable(ModuleKey key) => _sets.containsKey(key);

  List<Provset> provsets(ModuleKey key) => _sets[key] ?? const [];

  Provset? provset(String key) {
    final i = key.lastIndexOf('/');
    final module = ModuleKey.parse(key.substring(0, i));
    for (final p in provsets(module)) {
      if (p.testId == key.substring(i + 1)) return p;
    }
    return null;
  }

  int get totalProvsets => _sets.values.fold(0, (n, l) => n + l.length);
}

// ---------------------------------------------------------------- labels

const subjects = ['sva', 'spanska'];

const subjectLabels = {
  'sva': 'Svenska som andraspråk (SVA)',
  'spanska': 'Spanska',
};

const subjectShort = {'sva': 'SVA', 'spanska': 'Spanska'};

const levelsBySubject = {
  'sva': ['lgr22_year_9', 'gy25_level_1', 'gy25_level_2', 'gy25_level_3'],
  'spanska': ['lgr22_year_9'],
};

const levelLabels = {
  'lgr22_year_9': 'Årskurs 9',
  'gy25_level_1': 'Nivå 1 (gymnasiet)',
  'gy25_level_2': 'Nivå 2 (gymnasiet)',
  'gy25_level_3': 'Nivå 3 (gymnasiet)',
};

const levelShort = {
  'lgr22_year_9': 'Åk 9',
  'gy25_level_1': 'Nivå 1',
  'gy25_level_2': 'Nivå 2',
  'gy25_level_3': 'Nivå 3',
};

const skills = ['reading', 'writing', 'speaking', 'listening'];

const skillLabels = {
  'reading': 'Läsförståelse',
  'writing': 'Skriftlig produktion',
  'speaking': 'Muntlig produktion',
  'listening': 'Hörförståelse',
};

const taskTypeLabels = {
  'presentation': 'Muntligt anförande',
  'discussion': 'Samtalsövning',
  'column': 'Krönika',
  'letter_to_editor': 'Insändare',
  'guide': 'Guide',
  'article': 'Förklarande artikel',
  'debate_article': 'Debattartikel',
  'short_story': 'Novell',
  'review': 'Recension',
  'pm': 'PM',
};

String moduleLabel(ModuleKey k) =>
    '${subjectShort[k.subject]} · ${levelShort[k.level]} · ${skillLabels[k.skill]}';
