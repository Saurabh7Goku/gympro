import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/data/moves.dart';
import 'package:gympro/ui/coach.dart';

const _c = CoachColors(
  skin: Color(0xFFE9B48F), skinFar: Color(0xFFC08A68), top: Color(0xFF5A2BE8), shorts: Color(0xFF1D1140), shortsFar: Color(0xFF120A2B), hair: Color(0xFF2A1A14), shoe: Color(0xFFFFFFFF),
  hot: Color(0xFFFF5A1F), steel: Color(0xFF8A80A8), plate: Color(0xFF2B2147), prop: Color(0xFFB9A9EE), propEdge: Color(0xFF8E7BD0), floor: Color(0xFFD8CCFF),
);

void main() {
  test('every movement draws at every moment', () async {
    final names = moves.keys.toList();
    final low = <String, double>{}, jumps = <String>[];
    for (final m in moves.entries) {
      expect(m.value.beats.length, greaterThanOrEqualTo(2), reason: m.key);
      // No joint may jump between two neighbouring moments.
      Figure3 at(double s) => Figure3(m.value.at(s).$1, front: m.value.front);
      for (var s = 0.0; s < m.value.seconds; s += .002) {
        final a = at(s).points.toList(), b = at(s + .002).points.toList();
        for (var i = 0; i < a.length; i++) {
          if ((a[i] - b[i]).distance > 7) jumps.add('${m.key} at ${s.toStringAsFixed(2)} joint $i');
        }
      }
      for (var t = 0.0; t < 1; t += .05) {
        final f = Figure3(m.value.at(t * m.value.seconds).$1, front: m.value.front);
        for (final p in f.points) {
          expect(p.dx.isFinite && p.dy.isFinite, isTrue, reason: m.key);
          if (m.value.floor && p.dy < -3) low.update(m.key, (v) => v < p.dy ? v : p.dy, ifAbsent: () => p.dy);
        }
      }
    }
    expect(jumps, isEmpty);
    final out = Platform.environment['COACH'];
    if (out == null) {
      expect(low, isEmpty, reason: 'These go through the floor');
      return;
    }
    // One row per move: the figure at the end of each of its first beats.
    const w = 170.0, h = 170.0, per = 4, cols = 3, rows = 9;
    for (var page = 0; page * cols * rows < names.length; page++) {
      final rec = ui.PictureRecorder(), canvas = Canvas(rec);
      canvas.drawRect(const Rect.fromLTWH(0, 0, w * per * cols, h * rows), Paint()..color = const Color(0xFFEDE7FF));
      for (var i = 0; i < cols * rows && page * cols * rows + i < names.length; i++) {
        final m = moves[names[page * cols * rows + i]]!;
        var at = 0.0;
        final stops = <double>[];
        for (final b in m.beats) {
          stops.add(at + b.$2 / 2);
          at += b.$2;
          stops.add(at);
        }
        for (var k = 0; k < per; k++) {
          final t = stops[(k * stops.length / per).floor()] / m.seconds;
          canvas.save();
          canvas.translate((i % cols) * w * per + k * w, (i ~/ cols) * h);
          canvas.clipRect(const Rect.fromLTWH(1, 1, w - 2, h - 2));
          CoachPainter(m, AlwaysStoppedAnimation(t.clamp(0, .9999)), const {'shoulders'}, _c, inset: const EdgeInsets.all(12)).paint(canvas, const Size(w, h));
          if (k == 0) {
            // Plain marks stand in for text, which needs a font: page order is the list order.
            canvas.drawCircle(const Offset(8, 8), 4, Paint()..color = Colors.red);
          }
          canvas.restore();
        }
      }
      final img = await rec.endRecording().toImage((w * per * cols).round(), (h * rows).round());
      File('$out/coach$page.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    }
    File('$out/names.txt').writeAsStringSync([for (var i = 0; i < names.length; i++) '${i ~/ 27}/${i % 27 ~/ 3}/${i % 3} ${names[i]}'].join('\n'));
    expect(low, isEmpty, reason: 'These go through the floor');
  });
}
