import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class Point {
  const Point(this.label, this.value);
  /// Shown on the axis and in the readout, for example "12 Nov" or "Nov".
  final String label;
  final double value;
}

double _niceStep(double range, int lines) {
  if (range <= 0) return 1;
  final raw = range / lines, mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  for (final m in const [1, 2, 2.5, 5, 10]) {
    if (raw <= m * mag) return m * mag;
  }
  return 10 * mag;
}

/// Shared touch handling. Drag or tap anywhere on the plot to read a value.
/// Without a selection the newest point is the one that is labelled.
class _Plot extends StatefulWidget {
  const _Plot({required this.points, required this.format, required this.height, required this.paint, required this.summary, this.start});
  final int? start;
  final List<Point> points;
  final String Function(double) format;
  final double height;
  final String summary;
  final CustomPainter Function(BuildContext context, int? selected, double grown) paint;
  @override
  State<_Plot> createState() => _PlotState();
}

class _PlotState extends State<_Plot> {
  int? _at;

  void _pick(Offset p, double width) {
    final plot = width - _axis;
    final i = ((p.dx / plot) * widget.points.length).floor().clamp(0, widget.points.length - 1);
    if (i != _at) setState(() => _at = i);
  }

  @override
  Widget build(BuildContext context) {
    final i = _at != null && _at! < widget.points.length ? _at : null;
    final shown = widget.points[i ?? widget.start ?? widget.points.length - 1];
    return Semantics(
      label: widget.summary,
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(text: widget.format(shown.value), style: context.t.titleMedium, children: [TextSpan(text: '  ${shown.label}', style: context.t.bodySmall)])),
          const SizedBox(height: Gap.s),
          LayoutBuilder(builder: (context, box) => MouseRegion(
                onHover: (e) => _pick(e.localPosition, box.maxWidth),
                onExit: (_) => setState(() => _at = null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _pick(d.localPosition, box.maxWidth),
                  onHorizontalDragUpdate: (d) => _pick(d.localPosition, box.maxWidth),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
                    builder: (context, t, _) => CustomPaint(size: Size(box.maxWidth, widget.height), painter: widget.paint(context, i, t)),
                  ),
                ),
              )),
        ]),
      ),
    );
  }
}

const _axis = 44.0, _foot = 24.0;

void _text(Canvas canvas, String s, TextStyle style, Offset at, {TextAlign align = TextAlign.left}) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  tp.paint(canvas, Offset(switch (align) { TextAlign.center => at.dx - tp.width / 2, TextAlign.right => at.dx - tp.width, _ => at.dx }, at.dy));
}

/// One measure over time.
class TrendChart extends StatelessWidget {
  const TrendChart({required this.points, required this.format, this.height = 170, this.goal, required this.name, super.key});
  final List<Point> points;
  final String Function(double) format;
  final double height;
  final double? goal;
  final String name;

  @override
  Widget build(BuildContext context) => _Plot(
        points: points, format: format, height: height,
        summary: '$name, from ${format(points.first.value)} on ${points.first.label} to ${format(points.last.value)} on ${points.last.label}',
        paint: (context, at, t) => _TrendPainter(points, at, goal, t, context.c, context.t.bodySmall!.copyWith(fontSize: 12)),
      );
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.points, this.at, this.goal, this.grown, this.c, this.text);
  final double grown;
  final List<Point> points;
  final int? at;
  final double? goal;
  final Look c;
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _axis, h = size.height - _foot;
    final values = [for (final p in points) p.value, ?goal];
    var lo = values.reduce(math.min), hi = values.reduce(math.max);
    if (hi - lo < 1) {
      hi += .5;
      lo -= .5;
    }
    final step = _niceStep(hi - lo, 3);
    lo = (lo / step).floor() * step;
    hi = (hi / step).ceil() * step;
    double y(double v) => h - (v - lo) / (hi - lo) * (h - 10) - 2;
    double x(int i) => points.length == 1 ? w / 2 : 6 + i * (w - 12) / (points.length - 1);
    for (var v = lo; v <= hi + step / 2; v += step) {
      canvas.drawLine(Offset(0, y(v)), Offset(w, y(v)), Paint()..color = c.line);
      _text(canvas, step < 1 ? v.toStringAsFixed(1) : v.toStringAsFixed(step % 1 == 0 ? 0 : 1), text, Offset(size.width, y(v) - 8), align: TextAlign.right);
    }
    if (goal != null) {
      for (var dx = 0.0; dx < w; dx += 9) {
        canvas.drawLine(Offset(dx, y(goal!)), Offset(math.min(dx + 5, w), y(goal!)), Paint()..color = c.muted..strokeWidth = 1.5);
      }
      _text(canvas, 'Goal', text.copyWith(color: c.muted, fontWeight: FontWeight.w600), Offset(2, y(goal!) - 18));
    }
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      i == 0 ? path.moveTo(x(i), y(points[i].value)) : path.lineTo(x(i), y(points[i].value));
    }
    if (grown < 1) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, -10, w * Curves.easeInOutCubic.transform(grown) + 1, size.height));
    }
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round..color = c.chart);
    if (grown < 1) canvas.restore();
    final m = at ?? points.length - 1;
    if (at != null) canvas.drawLine(Offset(x(m), 0), Offset(x(m), h), Paint()..color = c.steel);
    if (grown == 1) {
      canvas.drawCircle(Offset(x(m), y(points[m].value)), 7, Paint()..color = c.surface);
      canvas.drawCircle(Offset(x(m), y(points[m].value)), 5, Paint()..color = c.chart);
    }
    _text(canvas, points.first.label, text, Offset(0, h + 6));
    if (points.length > 1) _text(canvas, points.last.label, text, Offset(w, h + 6), align: TextAlign.right);
  }

  @override
  bool shouldRepaint(_TrendPainter o) => o.grown != grown || o.points != points || o.at != at || o.c != c;
}

/// Amounts per period or category, from a zero baseline.
class ColumnChart extends StatelessWidget {
  const ColumnChart({this.highlight, required this.points, required this.format, this.axis, this.height = 170, this.labelEvery = 1, required this.name, super.key});
  final List<Point> points;
  final String Function(double) format;
  /// Short form for the axis, for example "40k".
  final String Function(double)? axis;
  final double height;
  final int labelEvery;
  final String name;
  /// Read out until the chart is touched. The newest point when left out.
  final int? highlight;

  @override
  Widget build(BuildContext context) => _Plot(
        points: points, format: format, height: height,
        start: highlight,
        summary: '$name. ${points.map((p) => '${p.label}: ${format(p.value)}').join(', ')}',
        paint: (context, at, t) => _ColumnPainter(points, at, axis ?? format, labelEvery, t, context.c, context.t.bodySmall!.copyWith(fontSize: 12)),
      );
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter(this.points, this.at, this.axis, this.every, this.grown, this.c, this.text);
  final double grown;
  final List<Point> points;
  final int? at;
  final String Function(double) axis;
  final int every;
  final Look c;
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _axis, h = size.height - _foot;
    final top = points.map((p) => p.value).reduce(math.max);
    var step = _niceStep(top <= 0 ? 1 : top, 3);
    if (top <= 4) step = math.max(1, step.ceilToDouble());
    final hi = math.max(step, (top / step).ceil() * step);
    double y(double v) => h - v / hi * (h - 10);
    for (var v = 0.0; v <= hi + step / 2; v += step) {
      canvas.drawLine(Offset(0, y(v)), Offset(w, y(v)), Paint()..color = v == 0 ? c.steel : c.line);
      _text(canvas, axis(v), text, Offset(size.width, y(v) - 8), align: TextAlign.right);
    }
    final slot = w / points.length, bar = math.min(slot - 2, 34.0);
    for (var i = 0; i < points.length; i++) {
      // Each column starts a moment after the one before it.
      final turn = ((grown * 1.7 - .7 * i / math.max(1, points.length - 1))).clamp(0.0, 1.0);
      final x = slot * i + (slot - bar) / 2, v = points[i].value * Curves.easeOutCubic.transform(turn);
      if (v > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(Rect.fromLTRB(x, math.min(y(v), h - 2), x + bar, h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
          Paint()..color = at == null || at == i ? c.chart : c.chart.withValues(alpha: .4),
        );
      }
      if (i % every == 0) _text(canvas, points[i].label, text, Offset(slot * i + slot / 2, h + 6), align: TextAlign.center);
    }
  }

  @override
  bool shouldRepaint(_ColumnPainter o) => o.grown != grown || o.points != points || o.at != at || o.c != c;
}

/// Ranked amounts with the name and value written beside each bar.
class BarList extends StatelessWidget {
  const BarList({required this.points, required this.format, super.key});
  final List<Point> points;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final top = points.fold<double>(0, (a, p) => math.max(a, p.value));
    return Column(children: [
      for (final p in points)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: MergeSemantics(
            child: Row(children: [
              SizedBox(width: context.scaled(92), child: Text(p.label, style: context.t.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: top <= 0 ? .01 : (p.value / top).clamp(.01, 1)),
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, child) => FractionallySizedBox(widthFactor: v, child: child),
                    child: Container(height: 14, decoration: BoxDecoration(color: context.c.chart, borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)))),
                  ),
                ),
              ),
              Container(width: context.scaled(52), alignment: Alignment.centerRight, child: Text(format(p.value), style: context.t.labelMedium)),
            ]),
          ),
        ),
    ]);
  }
}
