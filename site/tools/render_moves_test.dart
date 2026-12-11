// Draws the app's own exercise figure, frame by frame, for the website.
//   OUT=<folder> flutter test site/tools/render_moves_test.dart
// then site/tools/encode.sh turns the frames into small video loops.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/data/exercise_library.dart';
import 'package:gympro/data/moves.dart';
import 'package:gympro/ui/coach.dart';

const ink = Color(0xFF0E1230), white = Color(0xFFFFFFFF), red = Color(0xFFE3241B), yellow = Color(0xFFFFC800);

/// Exercise, background, floor, highlight, shirt.
const picks = {
  'squat': ('Barbell_Squat', Color(0xFFFFC800), Color(0xFFF0B400), red, white),
  'bench': ('Barbell_Bench_Press_-_Medium_Grip', Color(0xFFE3241B), Color(0xFFC71A12), yellow, white),
  'pulldown': ('Wide-Grip_Lat_Pulldown', Color(0xFF1C4BE0), Color(0xFF153DC0), yellow, white),
  'raise': ('Side_Lateral_Raise', Color(0xFF0B9A56), Color(0xFF088347), yellow, white),
  'curl': ('Barbell_Curl', Color(0xFFE9EDF4), Color(0xFFD5DCE8), red, Color(0xFF1C4BE0)),
  'deadlift': ('Barbell_Deadlift', Color(0xFF1C4BE0), Color(0xFF153DC0), yellow, white),
  'thrust': ('Barbell_Hip_Thrust', Color(0xFFE3241B), Color(0xFFC71A12), yellow, white),
  'press': ('Dumbbell_Shoulder_Press', Color(0xFFFFC800), Color(0xFFF0B400), red, white),
  'pushup': ('Pushups', Color(0xFF0B9A56), Color(0xFF088347), yellow, white),
  'lunge': ('Dumbbell_Lunges', Color(0xFFE9EDF4), Color(0xFFD5DCE8), red, Color(0xFF1C4BE0)),
  'crunch': ('Crunches', Color(0xFFFFC800), Color(0xFFF0B400), red, white),
  'calf': ('Standing_Calf_Raises', Color(0xFF1C4BE0), Color(0xFF153DC0), yellow, white),
};

void main() {
  testWidgets('render', (tester) async {
    final out = Platform.environment['OUT']!;
    final library = (await tester.runAsync(ExerciseLibrary.load))!;
    for (final p in picks.entries) {
      final (id, bg, floor, hot, top) = p.value;
      final e = library.byId[id];
      final move = moveFor(e?.move);
      if (e == null || move == null) {
        debugPrint('MISSING $id ${library.all.where((x) => x.name.toLowerCase().contains(p.key)).map((x) => x.id).take(6)}');
        continue;
      }
      final colors = CoachColors(
        skin: const Color(0xFFB9774F), skinFar: const Color(0xFF8C5637), top: top, shorts: ink, shortsFar: const Color(0xFF070A1F), hair: ink, shoe: white, hot: hot,
        steel: const Color(0xFFB9C2D6), plate: ink, prop: Color.lerp(floor, ink, .35)!, propEdge: Color.lerp(floor, ink, .55)!, floor: floor);
      const fps = 30, side = 560.0;
      final frames = (move.seconds * fps).round();
      Directory('$out/${p.key}').createSync(recursive: true);
      debugPrint('${p.key} $frames ${e.name} | ${e.primary.join(',')}');
      await tester.runAsync(() async {
        for (var i = 0; i < frames; i++) {
          final rec = ui.PictureRecorder(), canvas = Canvas(rec);
          canvas.drawRect(const Rect.fromLTWH(0, 0, side, side), Paint()..color = bg);
          CoachPainter(move, AlwaysStoppedAnimation(i / frames), e.primary.toSet(), colors, inset: const EdgeInsets.fromLTRB(60, 60, 60, 84)).paint(canvas, const Size(side, side));
          final image = await rec.endRecording().toImage(side.round(), side.round());
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${p.key}/${'$i'.padLeft(4, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
        }
      });
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
