import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/catalog.dart';
import '../reading/engine.dart';

enum AttemptStatus { inProgress, paused, submitted }

/// One learner attempt at one provset. Submitted attempts are immutable;
/// a retry always creates a new attempt.
class Attempt {
  Attempt({
    required this.id,
    required this.provsetKey,
    required this.startedAt,
    this.items = const [],
  }) : updatedAt = startedAt;

  Attempt.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        provsetKey = j['provset'],
        status = AttemptStatus.values.byName(j['status']),
        startedAt = DateTime.parse(j['startedAt']),
        updatedAt = DateTime.parse(j['updatedAt']),
        submittedAt = j['submittedAt'] == null ? null : DateTime.parse(j['submittedAt']),
        activeMs = j['activeMs'] ?? 0,
        position = j['position'] ?? 0,
        items = [for (final i in j['items'] ?? const []) DrawnItem.fromJson(i)],
        responses = Map<String, String>.from(j['responses'] ?? const {}),
        score = j['score'] == null ? null : ReadingScore.fromJson(j['score']),
        draft = j['draft'] ?? '',
        notes = j['notes'] ?? '',
        checked = Set<String>.from(j['checked'] ?? const []),
        rehearsals = j['rehearsals'] ?? 0;

  final String id;
  final String provsetKey;
  AttemptStatus status = AttemptStatus.inProgress;
  final DateTime startedAt;
  DateTime updatedAt;
  DateTime? submittedAt;
  int activeMs = 0;
  int position = 0;

  // Reading
  final List<DrawnItem> items;
  Map<String, String> responses = {};
  ReadingScore? score;

  // Writing / speaking
  String draft = '';
  String notes = '';
  Set<String> checked = {};
  int rehearsals = 0;

  bool get isSubmitted => status == AttemptStatus.submitted;
  ModuleKey get module => ModuleKey.parse(provsetKey.substring(0, provsetKey.lastIndexOf('/')));

  Map<String, dynamic> toJson() => {
        'id': id,
        'provset': provsetKey,
        'status': status.name,
        'startedAt': startedAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'submittedAt': submittedAt?.toIso8601String(),
        'activeMs': activeMs,
        'position': position,
        'items': [for (final i in items) i.toJson()],
        'responses': responses,
        'score': score?.toJson(),
        'draft': draft,
        'notes': notes,
        'checked': checked.toList(),
        'rehearsals': rehearsals,
      };
}

class Achievement {
  const Achievement(this.id, this.title, this.description, this.icon);
  final String id;
  final String title;
  final String description;
  final String icon;
}

/// Proposed badge set (D19) — names and thresholds still need founder approval.
const badges = [
  Achievement('first', 'Första provset', 'Slutför ditt första provset.', '⭐'),
  Achievement('three', 'Tre provset', 'Slutför tre olika provset.', '📚'),
  Achievement('skills', 'Alla färdigheter', 'Slutför läsning, skrivande och tal.', '🎯'),
  Achievement('high', '80 % eller mer', 'Få minst 80 % på ett läsprovset.', '🏆'),
  Achievement('streak3', '3 dagar i rad', 'Öva tre dagar i följd.', '🔥'),
];

class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    final raw = _prefs.getString(_attemptsKey);
    if (raw != null) {
      for (final a in jsonDecode(raw) as List) {
        final attempt = Attempt.fromJson(a);
        _attempts[attempt.id] = attempt;
      }
    }
  }

  static const _attemptsKey = 'attempts_v1';
  final SharedPreferences _prefs;
  final _attempts = <String, Attempt>{};
  final _rng = Random();

  static Future<AppStore> open() async => AppStore(await SharedPreferences.getInstance());

  // ------------------------------------------------------------ settings

  bool get onboarded => _prefs.getBool('onboarded') ?? false;
  set onboarded(bool v) => _setBool('onboarded', v);

  bool get streakEnabled => _prefs.getBool('streakEnabled') ?? false;
  set streakEnabled(bool v) => _setBool('streakEnabled', v);

  /// Test switch standing in for a verified pass until checkout exists.
  bool get demoFullAccess => _prefs.getBool('demoFullAccess') ?? false;
  set demoFullAccess(bool v) => _setBool('demoFullAccess', v);

  String get lastSubject => _prefs.getString('lastSubject') ?? 'sva';
  String get lastLevel => _prefs.getString('lastLevel') ?? 'gy25_level_1';
  String get lastSkill => _prefs.getString('lastSkill') ?? 'reading';

  void rememberSelection(String subject, String level, String skill) {
    _prefs.setString('lastSubject', subject);
    _prefs.setString('lastLevel', level);
    _prefs.setString('lastSkill', skill);
    notifyListeners();
  }

  void _setBool(String key, bool v) {
    _prefs.setBool(key, v);
    notifyListeners();
  }

  bool canOpen(Provset p) => p.isFree || demoFullAccess;

  // ------------------------------------------------------------ attempts

  Iterable<Attempt> get attempts => _attempts.values;

  Attempt? attempt(String id) => _attempts[id];

  /// The unfinished attempt for a provset, if any — resume reopens it.
  Attempt? openAttempt(String provsetKey) {
    final open = attempts.where((a) => a.provsetKey == provsetKey && !a.isSubmitted).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return open.firstOrNull;
  }

  Attempt? get latestOpenAttempt {
    final open = attempts.where((a) => !a.isSubmitted).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return open.firstOrNull;
  }

  List<Attempt> submittedFor(String provsetKey) => attempts
      .where((a) => a.provsetKey == provsetKey && a.isSubmitted)
      .toList()
    ..sort((a, b) => b.submittedAt!.compareTo(a.submittedAt!));

  List<Attempt> get history => attempts.where((a) => a.isSubmitted).toList()
    ..sort((a, b) => b.submittedAt!.compareTo(a.submittedAt!));

  Attempt start(Provset p) {
    final now = DateTime.now();
    final attempt = Attempt(
      id: '${now.microsecondsSinceEpoch}-${_rng.nextInt(1 << 30)}',
      provsetKey: p.key,
      startedAt: now,
      // The draw and option order are persisted before any question is shown.
      items: p is ReadingSet ? drawAttempt(p, _rng) : const [],
    );
    _attempts[attempt.id] = attempt;
    save(attempt);
    return attempt;
  }

  void save(Attempt a) {
    if (a.status == AttemptStatus.paused) a.status = AttemptStatus.inProgress;
    a.updatedAt = DateTime.now();
    _persist();
  }

  void pause(Attempt a) {
    a.updatedAt = DateTime.now();
    a.status = AttemptStatus.paused;
    _persist();
  }

  void discard(Attempt a) {
    if (a.isSubmitted) return;
    _attempts.remove(a.id);
    _persist();
  }

  /// Idempotent: a second submit leaves the first result untouched.
  void submit(Attempt a, Provset p) {
    if (a.isSubmitted) return;
    if (p is ReadingSet) a.score = score(p, a.items, a.responses);
    a.status = AttemptStatus.submitted;
    a.submittedAt = DateTime.now();
    a.updatedAt = a.submittedAt!;
    _persist();
  }

  void _persist() {
    _prefs.setString(_attemptsKey, jsonEncode([for (final a in attempts) a.toJson()]));
    notifyListeners();
  }

  Future<void> resetAll() async {
    _attempts.clear();
    await _prefs.clear();
    notifyListeners();
  }

  // ------------------------------------------------------------ progress

  /// Unique completed provsets — retries do not inflate this.
  Set<String> get completedProvsets => {for (final a in history) a.provsetKey};

  int completedIn(ModuleKey m) => completedProvsets.where((k) => k.startsWith('${m.id}/')).length;

  ReadingScore? bestScore(String provsetKey) {
    ReadingScore? best;
    for (final a in submittedFor(provsetKey)) {
      if (a.score != null && (best == null || a.score!.ratio > best.ratio)) best = a.score;
    }
    return best;
  }

  /// Strict consecutive local calendar days with a completion, no grace day.
  int get streak {
    final days = {for (final a in history) _day(a.submittedAt!)};
    var day = _day(DateTime.now());
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(day)) {
      n++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return n;
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  Set<String> get earnedBadges {
    final done = completedProvsets;
    final skillsDone = {for (final k in done) ModuleKey.parse(k.substring(0, k.lastIndexOf('/'))).skill};
    return {
      if (done.isNotEmpty) 'first',
      if (done.length >= 3) 'three',
      if (skillsDone.containsAll(['reading', 'writing', 'speaking'])) 'skills',
      if (history.any((a) => a.score != null && a.score!.ratio >= 0.8)) 'high',
      if (streak >= 3) 'streak3',
    };
  }
}
