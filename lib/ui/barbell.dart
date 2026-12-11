import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../theme/app_theme.dart';

// Real gym plates have set colours, so these do not follow the theme.
const _small = Color(0xFF8A94A6), _white = Color(0xFFF2F4F8);

typedef _Plate = ({Color color, double size, double width});

final _rack = <double, _Plate>{
  25: (color: const Color(0xFFD5202C), size: 1, width: 1),
  20: (color: const Color(0xFF1B5FD0), size: 1, width: .86),
  15: (color: const Color(0xFFFFC629), size: .88, width: .76),
  10: (color: const Color(0xFF1D8A4E), size: .74, width: .68),
  5: (color: _white, size: .56, width: .6),
  2.5: (color: _small, size: .46, width: .5),
  1.25: (color: _small, size: .36, width: .44),
};

/// Shows which plates to put on each side of a 20 kg bar.
class PlateGuide extends StatelessWidget {
  const PlateGuide({required this.plates, this.height = 92, super.key});
  final List<double> plates;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: plates.isEmpty ? 'Empty bar' : 'Each side: ${plates.map(kg).join(', ')} kilograms',
        child: ExcludeSemantics(
          child: CustomPaint(size: Size(double.infinity, height), painter: _GuidePainter(plates, context.c, context.t.labelMedium!)),
        ),
      );
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.plates, this.c, this.text);
  final List<double> plates;
  final Look c;
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final steel = Paint()..color = c.steel;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(0, mid - 4, size.width, mid + 4), const Radius.circular(4)), steel);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(28, mid - 14, 38, mid + 14), const Radius.circular(3)), steel);
    final unit = ((size.width - 60) / (plates.length.clamp(1, 12))).clamp(16.0, 40.0);
    var x = 41.0;
    for (final kgs in plates) {
      final p = _rack[kgs]!;
      final w = unit * p.width, h = size.height * (.42 + p.size * .58);
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, mid - h / 2, w, h), const Radius.circular(5));
      canvas.drawRRect(r, Paint()..color = p.color);
      if (p.color == _white) {
        canvas.drawRRect(r.deflate(.5), Paint()
          ..style = PaintingStyle.stroke
          ..color = c.steel);
      }
      final dark = p.color.computeLuminance() > .28;
      final tp = TextPainter(text: TextSpan(text: kg(kgs), style: text.copyWith(color: dark ? const Color(0xFF172033) : Colors.white, height: 1)), textDirection: TextDirection.ltr)..layout();
      canvas.save();
      canvas.translate(x + w / 2, mid);
      canvas.rotate(-1.5708);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
      x += w + 2;
    }
  }

  @override
  bool shouldRepaint(_GuidePainter o) => o.plates != plates || o.c != c;
}
