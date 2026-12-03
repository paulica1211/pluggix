import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../content/catalog.dart';
import 'theme.dart';

class PluggixLogo extends StatelessWidget {
  const PluggixLogo({super.key, this.size = 30, this.color = PColors.ink});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Pluggix',
        child: ExcludeSemantics(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Pluggix',
                style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: color, letterSpacing: -0.5)),
            SizedBox(width: size * 0.12),
            Icon(Icons.check_circle_outline_rounded, size: size * 1.05, color: color),
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = PColors.purple, this.background = PColors.light, this.icon});
  final String text;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ]),
      );
}

/// Long passages: comfortable line height, selectable so learners can mark words.
class BodyText extends StatelessWidget {
  const BodyText(this.text, {super.key, this.size = 16});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) =>
      SelectableText(text, style: TextStyle(fontSize: size, height: 1.55, color: PColors.ink));
}

/// Three-segment ring: green correct, red incorrect, grey unanswered.
class ResultRing extends StatelessWidget {
  const ResultRing({super.key, required this.correct, required this.incorrect, required this.unanswered, this.size = 150});
  final int correct;
  final int incorrect;
  final int unanswered;
  final double size;

  @override
  Widget build(BuildContext context) {
    final total = correct + incorrect + unanswered;
    final pct = total == 0 ? 0 : (correct * 100 / total).round();
    return Semantics(
      label: '$pct procent rätt. $correct rätt, $incorrect fel, $unanswered ej besvarade.',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter([
            (correct, PColors.green),
            (incorrect, PColors.red),
            (unanswered, PColors.grey.withValues(alpha: 0.45)),
          ]),
          child: Center(
            child: ExcludeSemantics(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$pct %', style: TextStyle(fontSize: size * 0.2, fontWeight: FontWeight.w900)),
                const Text('Rätt svar', style: TextStyle(color: PColors.muted, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.segments);
  final List<(int, Color)> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final total = segments.fold<int>(0, (n, s) => n + s.$1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    if (total == 0) {
      canvas.drawArc(rect, 0, 2 * pi, false, paint..color = PColors.greyLight);
      return;
    }
    var start = -pi / 2;
    for (final (n, color) in segments) {
      if (n == 0) continue;
      final sweep = 2 * pi * n / total;
      canvas.drawArc(rect, start, sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}

class StatBox extends StatelessWidget {
  const StatBox({super.key, required this.label, required this.value, required this.color, required this.background});
  final String label;
  final String value;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 13)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 26)),
          ]),
        ),
      );
}

/// A source text shown as a collapsible card that keeps its place in the task.
class MaterialCard extends StatelessWidget {
  const MaterialCard(this.material, {super.key, this.initiallyExpanded = false});
  final SourceMaterial material;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          leading: const Icon(Icons.article_outlined, color: PColors.purple),
          title: Text(material.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            BodyText(material.content, size: 15),
            if (material.citation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(material.citation, style: const TextStyle(fontSize: 12, color: PColors.muted, fontStyle: FontStyle.italic)),
            ],
          ],
        ),
      );
}

/// Model text with each annotation anchor highlighted and numbered. Tapping a
/// highlight (or its card below) shows the label and explanation. Numbers keep
/// the meaning intact without colour.
class AnnotatedModel extends StatefulWidget {
  const AnnotatedModel({super.key, required this.assignment});
  final Assignment assignment;

  @override
  State<AnnotatedModel> createState() => _AnnotatedModelState();
}

class _AnnotatedModelState extends State<AnnotatedModel> {
  final _recognizers = <TapGestureRecognizer>[];
  int? _selected;

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _show(int i) {
    setState(() => _selected = i);
    final a = widget.assignment.annotations[i];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Pill('Kommentar ${i + 1}'),
            const SizedBox(height: 10),
            Text(a.label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(a.explanation, style: const TextStyle(fontSize: 15, height: 1.5)),
          ]),
        ),
      ),
    ).whenComplete(() => mounted ? setState(() => _selected = null) : null);
  }

  List<InlineSpan> _spans() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final text = widget.assignment.modelContent;
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final (i, a) in widget.assignment.annotations.indexed) {
      final at = text.indexOf(a.anchor, cursor);
      if (at < 0) continue; // the importer guarantees anchors; stay robust anyway
      spans.add(TextSpan(text: text.substring(cursor, at)));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: const EdgeInsets.only(right: 3),
          child: CircleAvatar(
            radius: 10,
            backgroundColor: PColors.purple,
            child: Text('${i + 1}', style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ),
      ));
      final r = TapGestureRecognizer()..onTap = () => _show(i);
      _recognizers.add(r);
      spans.add(TextSpan(
        text: a.anchor,
        recognizer: r,
        style: TextStyle(
          backgroundColor: _selected == i ? const Color(0xFFD7C4FA) : PColors.highlight,
          decoration: TextDecoration.underline,
          decorationColor: PColors.purple,
        ),
      ));
      cursor = at + a.anchor.length;
    }
    spans.add(TextSpan(text: text.substring(cursor)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assignment;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.modelTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Tryck på en markering för att läsa kommentaren.',
                style: TextStyle(fontSize: 13, color: PColors.muted)),
            const SizedBox(height: 14),
            Text.rich(TextSpan(children: _spans()), style: const TextStyle(fontSize: 16, height: 1.6)),
          ]),
        ),
      ),
      const SectionTitle('Kommentarer'),
      for (final (i, ann) in a.annotations.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _show(i),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: PColors.purple,
                    child: Text('${i + 1}', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(ann.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('”${ann.anchor}”',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: PColors.muted, fontStyle: FontStyle.italic)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

String formatDuration(int ms) {
  final m = ms ~/ 60000;
  if (m < 1) return 'under 1 min';
  if (m < 60) return '$m min';
  return '${m ~/ 60} h ${m % 60} min';
}

String formatDate(DateTime d) {
  const months = ['jan', 'feb', 'mar', 'apr', 'maj', 'jun', 'jul', 'aug', 'sep', 'okt', 'nov', 'dec'];
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} $hh:$mm';
}
