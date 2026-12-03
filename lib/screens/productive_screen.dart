import 'package:flutter/material.dart';

import '../content/catalog.dart';
import '../state/active_timer.dart';
import '../state/scope.dart';
import '../state/store.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'productive_review.dart';

/// One writing or speaking assignment: brief + sources, workspace, self-review.
/// No score is produced; completion records participation.
class ProductiveScreen extends StatefulWidget {
  const ProductiveScreen({super.key, required this.assignment, required this.attemptId});
  final Assignment assignment;
  final String attemptId;

  @override
  State<ProductiveScreen> createState() => _ProductiveScreenState();
}

class _ProductiveScreenState extends State<ProductiveScreen> with WidgetsBindingObserver, ActiveTimer {
  late AppStore _store;
  late Attempt _attempt;
  late final TextEditingController _text;
  bool _initialised = false;

  @override
  Attempt get timedAttempt => _attempt;
  @override
  AppStore get timerStore => _store;

  Assignment get a => widget.assignment;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = AppScope.store(context);
    _attempt = _store.attempt(widget.attemptId)!;
    if (!_initialised) {
      _initialised = true;
      _text = TextEditingController(text: a.isWriting ? _attempt.draft : _attempt.notes);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        startTimer();
        _store.save(_attempt);
      });
    }
  }

  @override
  void dispose() {
    stopTimer();
    _text.dispose();
    super.dispose();
  }

  int get _words => RegExp(r'\S+').allMatches(_text.text).length;

  void _onText(String v) {
    if (a.isWriting) {
      _attempt.draft = v;
    } else {
      _attempt.notes = v;
    }
    flushTimer();
    _store.save(_attempt);
  }

  void _toggle(String id, bool on) {
    setState(() => on ? _attempt.checked.add(id) : _attempt.checked.remove(id));
    _store.save(_attempt);
  }

  void _pauseAndLeave() {
    flushTimer();
    _store.pause(_attempt);
    Navigator.of(context).pop();
  }

  void _rehearsed() {
    setState(() => _attempt.rehearsals++);
    _store.save(_attempt);
  }

  Future<void> _finish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(a.isWriting ? 'Lämna in texten?' : 'Avsluta övningen?'),
        content: Text(a.isWriting
            ? 'Din text sparas och kan inte ändras efteråt. Sedan kan du jämföra med ett kommenterat exempel. '
                'Vill du skriva en ny version gör du ett nytt försök.'
            : 'Övningen markeras som genomförd. Du behöver inte ha bockat i alla punkter.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Inte än')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(a.isWriting ? 'Lämna in' : 'Avsluta'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    flushTimer();
    _store.submit(_attempt, a);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ProductiveReviewScreen(assignment: a, attemptId: _attempt.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final workLabel = a.isWriting ? 'Skriv' : 'Öva';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pauseAndLeave();
      },
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Pausa och gå tillbaka',
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: _pauseAndLeave,
            ),
            title: Text(skillLabels[a.module.skill]!),
            bottom: TabBar(
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              tabs: [
                const Tab(text: 'Uppgift'),
                Tab(text: workLabel),
                Tab(text: 'Granska (${_attempt.checked.length}/${a.checklist.length})'),
              ],
            ),
          ),
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: TabBarView(children: [
                  _briefTab(),
                  a.isWriting ? _writeTab() : _speakTab(),
                  _reviewTab(),
                ]),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: PColors.border))),
                child: Column(children: [
                  SizedBox(
                    width: double.infinity,
                    child: ListenableBuilder(
                      listenable: _text,
                      builder: (context, _) => FilledButton(
                        // An empty draft cannot be handed in; speaking never requires text.
                        onPressed: a.isWriting && _text.text.trim().isEmpty ? null : _finish,
                        child: Text(a.isWriting ? 'Lämna in' : 'Avsluta övningen'),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pauseAndLeave,
                    icon: const Icon(Icons.pause_rounded),
                    label: const Text('Pausa och fortsätt senare'),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _briefTab() => ListView(
        key: const PageStorageKey('brief'),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Wrap(spacing: 8, children: [
            Pill('Provset ${a.number}'),
            if (taskTypeLabels[a.taskType] != null) Pill(taskTypeLabels[a.taskType]!, icon: Icons.label_outline),
          ]),
          const SizedBox(height: 10),
          Text(a.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.25)),
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: BodyText(a.instructionContent))),
          if (a.materials.isNotEmpty) ...[
            const SectionTitle('Material'),
            for (final m in a.materials)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: MaterialCard(m)),
          ],
        ],
      );

  Widget _writeTab() => ListView(
        key: const PageStorageKey('write'),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Row(children: [
            const Expanded(child: Text('Din text', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            ListenableBuilder(
              listenable: _text,
              builder: (context, _) => Text('$_words ord', style: const TextStyle(color: PColors.muted)),
            ),
          ]),
          const SizedBox(height: 4),
          const Text('Sparas automatiskt på den här enheten.', style: TextStyle(fontSize: 12, color: PColors.muted)),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            onChanged: _onText,
            minLines: 14,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 16, height: 1.5),
            decoration: InputDecoration(
              hintText: 'Börja skriva här …',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          if (a.materials.isNotEmpty) ...[
            const SectionTitle('Källor'),
            for (final m in a.materials)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: MaterialCard(m)),
          ],
        ],
      );

  Widget _speakTab() => ListView(
        key: const PageStorageKey('speak'),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        children: [
          Card(
            color: PColors.light,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.record_voice_over_outlined, color: PColors.purple),
                  SizedBox(width: 10),
                  Expanded(child: Text('Öva högt', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 8),
                Text(
                  a.taskType == 'discussion'
                      ? 'Öva tillsammans med en kamrat – det räcker med en telefon – eller förbered dig själv enligt uppgiften. '
                          'Ingen inspelning behövs.'
                      : 'Säg ditt anförande högt, gärna för någon eller framför en spegel. Ingen inspelning behövs.',
                  style: const TextStyle(height: 1.45),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _rehearsed,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Jag har övat högt'),
                  ),
                ),
                if (_attempt.rehearsals > 0) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      '${_attempt.rehearsals == 1 ? 'Du har övat 1 gång.' : 'Du har övat ${_attempt.rehearsals} gånger.'} '
                      'Gå igenom checklistan under Granska och prova igen – eller titta på exemplet.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: PColors.muted, height: 1.4),
                    ),
                  ),
                ],
              ]),
            ),
          ),
          const SectionTitle('Stödord och anteckningar'),
          TextField(
            controller: _text,
            onChanged: _onText,
            minLines: 6,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            style: const TextStyle(fontSize: 16, height: 1.5),
            decoration: InputDecoration(
              hintText: 'Skriv korta stödord som hjälper dig att minnas ordningen …',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          if (a.materials.isNotEmpty) ...[
            const SectionTitle('Material'),
            for (final m in a.materials)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: MaterialCard(m)),
          ],
        ],
      );

  Widget _reviewTab() {
    // Speaking: the example opens after a first rehearsal. Writing: after hand-in.
    final exampleOpen = !a.isWriting && _attempt.rehearsals > 0;
    return ListView(
      key: const PageStorageKey('review'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        Text(a.checklistTitle, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        if (a.checklistIntro.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(a.checklistIntro, style: const TextStyle(height: 1.45, color: PColors.muted)),
        ],
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            for (final (i, item) in a.checklist.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              CheckboxListTile(
                value: _attempt.checked.contains(item.id),
                onChanged: (v) => _toggle(item.id, v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                title: Text(item.label, style: const TextStyle(fontSize: 15, height: 1.4)),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        Text('Du har gått igenom ${_attempt.checked.length} av ${a.checklist.length} punkter.',
            textAlign: TextAlign.center, style: const TextStyle(color: PColors.muted)),
        const SizedBox(height: 18),
        if (a.isWriting)
          const _Hint(
            icon: Icons.lock_clock_outlined,
            text: 'Det kommenterade exemplet visas när du har lämnat in din text.',
          )
        else if (exampleOpen)
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ModelScreen(assignment: a))),
            icon: const Icon(Icons.auto_stories_outlined),
            label: const Text('Visa kommenterat exempel'),
          )
        else
          const _Hint(
            icon: Icons.lock_clock_outlined,
            text: 'Det kommenterade exemplet öppnas när du har övat högt en gång.',
          ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: PColors.light, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(icon, color: PColors.purple),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
        ]),
      );
}

class ModelScreen extends StatelessWidget {
  const ModelScreen({super.key, required this.assignment});
  final Assignment assignment;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kommenterat exempel')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                children: [
                  const Text(
                    'Exemplet visar ett sätt att lösa uppgiften – inte det enda rätta svaret.',
                    style: TextStyle(color: PColors.muted),
                  ),
                  const SizedBox(height: 12),
                  AnnotatedModel(assignment: assignment),
                ],
              ),
            ),
          ),
        ),
      );
}
