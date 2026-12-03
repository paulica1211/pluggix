import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/catalog.dart';
import '../reading/engine.dart';
import '../state/active_timer.dart';
import '../state/scope.dart';
import '../state/store.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'reading_results.dart';

class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key, required this.set, required this.attemptId});
  final ReadingSet set;
  final String attemptId;

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> with WidgetsBindingObserver, ActiveTimer {
  late AppStore _store;
  late Attempt _attempt;
  final _controllers = <String, TextEditingController>{};

  @override
  Attempt get timedAttempt => _attempt;
  @override
  AppStore get timerStore => _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = AppScope.store(context);
    _attempt = _store.attempt(widget.attemptId)!;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      startTimer();
      _store.save(_attempt); // resuming leaves the paused state
    });
  }

  @override
  void dispose() {
    stopTimer();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<DrawnItem> get _items => _attempt.items;
  DrawnItem get _item => _items[_attempt.position];
  Passage get _passage => widget.set.block(_item.textId);
  Question get _question => _passage.question(_item.questionId);
  int get _answered => _items.where((i) => (_attempt.responses[i.key] ?? '').trim().isNotEmpty).length;

  void _answer(String value) {
    setState(() {
      if (value.isEmpty) {
        _attempt.responses.remove(_item.key);
      } else {
        _attempt.responses[_item.key] = value;
      }
    });
    flushTimer();
    _store.save(_attempt);
  }

  void _goTo(int position) {
    FocusScope.of(context).unfocus();
    setState(() => _attempt.position = position.clamp(0, _items.length - 1));
    flushTimer();
    _store.save(_attempt);
  }

  void _pauseAndLeave() {
    flushTimer();
    _store.pause(_attempt);
    Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final unanswered = _items.length - _answered;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lämna in provsetet?'),
        content: Text(unanswered == 0
            ? 'Du har besvarat alla ${_items.length} frågor. Efter inlämning kan du inte ändra dina svar.'
            : 'Du har $unanswered obesvarade frågor. De räknas som 0 poäng och visas som ”Ej besvarad”. '
                'Efter inlämning kan du inte ändra dina svar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Fortsätt svara')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Lämna in')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final previousBest = _store.bestScore(widget.set.key);
    flushTimer();
    _store.submit(_attempt, widget.set);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ReadingResultScreen(set: widget.set, attemptId: _attempt.id, previousBest: previousBest),
    ));
  }

  void _openOverview() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Alla frågor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('$_answered av ${_items.length} besvarade', style: const TextStyle(color: PColors.muted)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (i, item) in _items.indexed)
                Semantics(
                  button: true,
                  label: 'Fråga ${i + 1}, ${(_attempt.responses[item.key] ?? '').isEmpty ? 'ej besvarad' : 'besvarad'}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.pop(context);
                      _goTo(i);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: (_attempt.responses[item.key] ?? '').isEmpty ? Colors.white : PColors.light,
                        border: Border.all(
                          color: i == _attempt.position ? PColors.purple : PColors.border,
                          width: i == _attempt.position ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.length;
    final pos = _attempt.position;
    final blockIndex = widget.set.blocks.indexOf(_passage);
    final isLast = pos == total - 1;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final questionPane = ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        if (!wide) _PassageCard(passage: _passage, index: blockIndex, count: widget.set.blocks.length),
        if (!wide) const SizedBox(height: 18),
        Text('Fråga ${pos + 1}', style: const TextStyle(color: PColors.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(_question.prompt, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.35)),
        const SizedBox(height: 16),
        _answerInput(),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pauseAndLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Pausa och gå tillbaka',
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: _pauseAndLeave,
          ),
          title: Text(skillLabels['reading']!),
          actions: [
            IconButton(tooltip: 'Översikt över frågor', icon: const Icon(Icons.grid_view_rounded), onPressed: _openOverview),
          ],
        ),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Text('Fråga ${pos + 1} av $total', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Flexible(
                    child: Text('$_answered besvarade',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: PColors.muted)),
                  ),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (pos + 1) / total,
                    minHeight: 8,
                    backgroundColor: PColors.border,
                    color: PColors.purple,
                  ),
                ),
              ]),
            ),
            Expanded(
              child: wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(
                        child: _PassagePane(
                          key: PageStorageKey('passage-${_passage.textId}'),
                          passage: _passage,
                          index: blockIndex,
                          count: widget.set.blocks.length,
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: questionPane),
                    ])
                  : questionPane,
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: PColors.border))),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pos == 0 ? null : () => _goTo(pos - 1),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Föregående'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: isLast
                        ? FilledButton(onPressed: _submit, child: const Text('Lämna in'))
                        : FilledButton.icon(
                            onPressed: () => _goTo(pos + 1),
                            icon: const Text('Nästa'),
                            label: const Icon(Icons.arrow_forward),
                          ),
                  ),
                ]),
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
    );
  }

  Widget _answerInput() {
    final q = _question;
    final current = _attempt.responses[_item.key];
    if (q.isMultipleChoice) {
      return Column(children: [
        for (final id in _item.optionOrder)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              text: q.optionById(id).text,
              selected: current == id,
              onTap: () => _answer(current == id ? '' : id),
            ),
          ),
      ]);
    }
    final controller = _controllers.putIfAbsent(_item.key, () => TextEditingController(text: current ?? ''));
    final numeric = q.type == 'number_answer';
    return TextField(
      key: ValueKey(_item.key),
      controller: controller,
      onChanged: (v) => _answer(v.trim()),
      keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      inputFormatters: numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,.\-]'))] : null,
      textInputAction: TextInputAction.done,
      style: const TextStyle(fontSize: 17),
      decoration: InputDecoration(
        labelText: numeric ? 'Skriv svaret med siffror' : 'Skriv ditt svar',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.text, required this.selected, required this.onTap});
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? PColors.light : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: selected ? PColors.purple : PColors.border, width: selected ? 2 : 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(children: [
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: selected ? PColors.purple : PColors.muted),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 16, height: 1.35))),
              ]),
            ),
          ),
        ),
      );
}

/// Compact card that opens the full passage; keeps reading context one tap away.
class _PassageCard extends StatelessWidget {
  const _PassageCard({required this.passage, required this.index, required this.count});
  final Passage passage;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) => Card(
        color: PColors.light,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => showPassage(context, passage, index, count),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.menu_book_rounded, color: PColors.purple),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Text ${index + 1} av $count', style: const TextStyle(fontSize: 12, color: PColors.muted)),
                  Text(passage.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ]),
              ),
              const Text('Läs texten', style: TextStyle(color: PColors.purple, fontWeight: FontWeight.w700)),
              const Icon(Icons.chevron_right, color: PColors.purple),
            ]),
          ),
        ),
      );
}

void showPassage(BuildContext context, Passage passage, int index, int count) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 1,
      builder: (context, controller) => _PassagePane(
        passage: passage,
        index: index,
        count: count,
        controller: controller,
      ),
    ),
  );
}

class _PassagePane extends StatelessWidget {
  const _PassagePane({super.key, required this.passage, required this.index, required this.count, this.controller});
  final Passage passage;
  final int index;
  final int count;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
        children: [
          Text('Text ${index + 1} av $count', style: const TextStyle(color: PColors.muted)),
          const SizedBox(height: 4),
          Text(passage.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.25)),
          if (passage.instructions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(passage.instructions, style: const TextStyle(color: PColors.muted, fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 16),
          BodyText(passage.content, size: 17),
          if (passage.citation.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(passage.citation, style: const TextStyle(fontSize: 12, color: PColors.muted)),
          ],
        ],
      );
}
