import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'ui.dart';

/// The colours of the website: fixed order, checked for colour blindness
const _colors = [Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894), Color(0xFFF2A600), Color(0xFFEE7FAC), Color(0xFF008A17)];
Color _color(int i) => _colors[i % _colors.length];

/// Chart with a table of the same figures. The server sends the data: type, title, labels, series, note, basis, empty.
Widget chart(Json? c) {
  if (c == null || c.isEmpty) return const SizedBox.shrink();
  final series = c.list('series');
  final labels = c.strings('labels');
  List<Object?> values(Json s) => switch (s['values']) { final List<dynamic> l => l, final Map<dynamic, dynamic> m => m.values.toList(), _ => const [] };
  final data = [for (final s in series) [for (final v in values(s)) v == null ? null : toNumber(v)]];
  final hasData = data.any((s) => s.any((v) => v != null && v != 0));
  String figure(Object? v, List<Object?> all) => v == null ? '–' : number(v, all.any((x) => toNumber(x) % 1 != 0) ? 2 : 0);
  return panel(c.text('title'), trailing: blank(c['basis']) ? null : basis(c.text('basis')), [
    if (!blank(c['note'])) Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 0), child: Text(c.text('note'), style: const TextStyle(fontSize: .81 * rem, color: Palette.ink2))),
    if (!hasData)
      empty(c.text('empty'), '', 'bar-chart')
    else
      body(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          image: true, label: c.text('title'),
          child: ExcludeSemantics(
            child: switch (c.text('type')) {
              'doughnut' => _Doughnut(labels, data.first),
              'hbar' => _Bars(labels, data, [for (final s in series) s.text('name')]),
              final type => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
                  if (series.length > 1) _Legend([for (final s in series) s.text('name')]),
                  SizedBox(height: 210, child: CustomPaint(painter: _Axes(labels, data, line: type == 'line'))),
                ]),
            },
          ),
        ),
        const SizedBox(height: 8),
        Fold('Show as table', SiteTable(['', for (final s in series) num_(s.text('name'))], [
          for (final (i, l) in labels.indexed) [l, for (final s in series) figure(values(s).elementAtOrNull(i), values(s))],
        ])),
      ])),
  ]);
}

class _Legend extends StatelessWidget {
  const _Legend(this.names);
  final List<String> names;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 14, runSpacing: 4, children: [for (final (i, n) in names.indexed) _LegendEntry(i, n)]);
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry(this.i, this.text);
  final int i;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: _color(i), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 12, color: Palette.ink2))),
      ]);
}

class _Doughnut extends StatelessWidget {
  const _Doughnut(this.labels, this.values);
  final List<String> labels;
  final List<double?> values;

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox.square(dimension: 170, child: CustomPaint(painter: _DoughnutPainter([for (final v in values) v ?? 0]))),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 4, children: [for (final (i, l) in labels.indexed) _LegendEntry(i, '$l: ${number(values.elementAtOrNull(i))}')]),
      ]);
}

class _DoughnutPainter extends CustomPainter {
  const _DoughnutPainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    final radius = size.shortestSide / 2;
    final width = radius * .38;
    final arc = Rect.fromCircle(center: size.center(Offset.zero), radius: radius - width / 2);
    final gap = values.where((v) => v > 0).length > 1 ? .025 : 0.0;
    var from = -pi / 2;
    for (final (i, v) in values.indexed) {
      final sweep = v / total * 2 * pi;
      if (sweep > gap) canvas.drawArc(arc, from + gap / 2, sweep - gap, false, Paint()..style = PaintingStyle.stroke..strokeWidth = width..color = _color(i));
      from += sweep;
    }
  }

  @override
  bool shouldRepaint(_DoughnutPainter old) => old.values != values;
}

/// Horizontal bars, with the figure at the end of each
class _Bars extends StatelessWidget {
  const _Bars(this.labels, this.data, this.names);
  final List<String> labels;
  final List<List<double?>> data;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final top = data.expand((s) => s).nonNulls.fold(0.0, max);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 9, children: [
      if (names.length > 1) _Legend(names),
      for (final (i, l) in labels.indexed)
        Row(children: [
          SizedBox(width: 108, child: Text(l, style: const TextStyle(fontSize: 12, color: Palette.ink2, height: 1.25), maxLines: 2, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              for (final (s, values) in data.indexed)
                Row(children: [
                  Flexible(
                    flex: top == 0 ? 0 : ((values.elementAtOrNull(i) ?? 0) / top * 1000).round(),
                    child: Container(height: 16, decoration: BoxDecoration(color: _color(s), borderRadius: BorderRadius.circular(4))),
                  ),
                  Padding(padding: const EdgeInsets.only(left: 6), child: Text(plainNumber(values.elementAtOrNull(i)), style: const TextStyle(fontSize: 11, color: Palette.ink))),
                  Spacer(flex: top == 0 ? 1 : (1000 - (values.elementAtOrNull(i) ?? 0) / top * 1000).round() + 1),
                ]),
            ]),
          ),
        ]),
    ]);
  }
}

/// Columns or lines on two axes
class _Axes extends CustomPainter {
  const _Axes(this.labels, this.data, {required this.line});
  final List<String> labels;
  final List<List<double?>> data;
  final bool line;

  TextPainter _text(String t, {double width = 200}) =>
      TextPainter(text: TextSpan(text: t, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Palette.ink2)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')..layout(maxWidth: width);

  @override
  void paint(Canvas canvas, Size size) {
    final top = data.expand((s) => s).nonNulls.fold(0.0, max);
    // A step of 1, 2 or 5 times a power of ten gives at most five lines
    var step = pow(10, (log(max(top, 1) / 4) / ln10).floor()).toDouble();
    for (final factor in [1, 2, 5, 10]) {
      if (step * factor * 4 >= top) {
        step *= factor;
        break;
      }
    }
    step = max(step, 1);
    final lines = max(1, (top / step).ceil());
    final marks = [for (var i = 0; i <= lines; i++) _text(number(step * i))];
    final left = marks.map((m) => m.width).reduce(max) + 8;
    const bottom = 22.0;
    final area = Rect.fromLTRB(left, 6, size.width, size.height - bottom);
    double y(double v) => area.bottom - v / (step * lines) * area.height;
    final grid = Paint()..color = Palette.line2..strokeWidth = 1;
    for (final (i, m) in marks.indexed) {
      canvas.drawLine(Offset(left, y(step * i)), Offset(size.width, y(step * i)), grid);
      m.paint(canvas, Offset(left - 8 - m.width, y(step * i) - m.height / 2));
    }
    canvas.drawLine(area.bottomLeft, area.bottomRight, Paint()..color = Palette.field);
    final slot = area.width / max(1, labels.length);
    double x(int i) => area.left + slot * (i + .5);
    final widest = labels.map((l) => _text(l, width: 90).width).fold(0.0, max);
    final every = max(1, ((widest + 8) / slot).ceil());
    for (final (i, l) in labels.indexed) {
      if (i % every != 0) continue;
      final t = _text(l, width: 90);
      t.paint(canvas, Offset((x(i) - t.width / 2).clamp(0, size.width - t.width), area.bottom + 5));
    }
    for (final (s, values) in data.indexed) {
      final paint = Paint()..color = _color(s);
      if (line) {
        final points = [for (final (i, v) in values.indexed) if (v != null) Offset(x(i), y(v))];
        if (points.isEmpty) continue;
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final p in points.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, Paint()..color = _color(s)..style = PaintingStyle.stroke..strokeWidth = 2..strokeJoin = StrokeJoin.round);
        for (final p in points) {
          canvas
            ..drawCircle(p, 4.5, Paint()..color = Colors.white)
            ..drawCircle(p, 3, paint);
        }
      } else {
        final width = min(20.0, slot * .75 / data.length);
        for (final (i, v) in values.indexed) {
          if (v == null || v <= 0) continue;
          final from = x(i) - width * data.length / 2 + width * s;
          canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(from + .5, y(v), from + width - .5, area.bottom), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Axes old) => old.data != data || old.labels != labels;
}
