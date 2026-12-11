import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// An animated trainer drawn by the app. Poses are described by where the
/// hips, hands and feet are, and the joints between them are solved, so hands
/// stay on the bar and feet stay on the floor while the figure moves.
///
/// Units are about a centimetre. The floor is y = 0 and y points up. In side
/// view the figure faces right.

enum Hold { none, bar, db, kb, plate, ball, rope, ez }

enum _Kind { angles, at, body, mix }

/// How an arm or leg is placed.
@immutable
class Limb {
  /// Angles from straight down, positive forwards (outwards in front view).
  /// [flex] bends the elbow forwards or the knee backwards.
  const Limb(double angle, [double flex = 0]) : a = angle, b = flex, bend = 0, p = null, q = null, _kind = _Kind.angles;
  /// Puts the hand or ankle at a fixed point.
  const Limb.at(double x, double y, [this.bend = 0]) : a = x, b = y, p = null, q = null, _kind = _Kind.at;
  /// Puts the hand at a point measured from the shoulder: [f] in front of the
  /// chest and [u] towards the head.
  const Limb.body(double f, double u, [this.bend = 0]) : a = f, b = u, p = null, q = null, _kind = _Kind.body;
  const Limb._mix(this.p, this.q, this.a) : b = 0, bend = 0, _kind = _Kind.mix;
  final double a, b;
  /// The two placements being blended when they are described differently.
  final Limb? p, q;
  /// Which way the middle joint points. 0 uses the natural side. In front view 2
  /// keeps it on one side of the screen and 3 on the outer side, for hands that
  /// pass in front of the body.
  final double bend;
  final _Kind _kind;

  static Limb lerp(Limb p, Limb q, double t) {
    if (p._kind != q._kind) return t <= 0 ? p : t >= 1 ? q : Limb._mix(p, q, t);
    final a = lerpDouble(p.a, q.a, t)!, b = lerpDouble(p.b, q.b, t)!;
    return switch (q._kind) { _Kind.angles => Limb(a, b), _Kind.at => Limb.at(a, b, q.bend), _Kind.body => Limb.body(a, b, q.bend), _Kind.mix => q };
  }
}

@immutable
class Pose {
  const Pose({this.x = 0, this.y = 93, this.lean = 2, this.arch = 0, this.head = 0, this.arm = const Limb(4, 8), this.arm2, this.leg = const Limb.at(0, 7), this.leg2, this.foot = 0, this.foot2, this.turn = 0});
  /// Hip position.
  final double x, y;
  /// Degrees from upright, positive forwards.
  final double lean;
  /// How far the spine bows towards the back.
  final double arch;
  /// Head tilt on top of the lean.
  final double head;
  final Limb arm, leg;
  /// The far arm and leg. They mirror the near ones when left out.
  final Limb? arm2, leg2;
  /// Degrees the toes point down.
  final double foot;
  final double? foot2;
  /// Shoulder rotation in front view, from -1 to 1.
  final double turn;

  Pose withArms(Limb near, Limb? far) => Pose(x: x, y: y, lean: lean, arch: arch, head: head, arm: near, arm2: far, leg: leg, leg2: leg2, foot: foot, foot2: foot2, turn: turn);

  static Pose lerp(Pose p, Pose q, double t) {
    double n(double a, double b) => lerpDouble(a, b, t)!;
    return Pose(
      x: n(p.x, q.x), y: n(p.y, q.y), lean: n(p.lean, q.lean), arch: n(p.arch, q.arch), head: n(p.head, q.head),
      arm: Limb.lerp(p.arm, q.arm, t), arm2: p.arm2 == null && q.arm2 == null ? null : Limb.lerp(p.arm2 ?? p.arm, q.arm2 ?? q.arm, t),
      leg: Limb.lerp(p.leg, q.leg, t), leg2: p.leg2 == null && q.leg2 == null ? null : Limb.lerp(p.leg2 ?? p.leg, q.leg2 ?? q.leg, t),
      foot: n(p.foot, q.foot), foot2: p.foot2 == null && q.foot2 == null ? null : n(p.foot2 ?? p.foot, q.foot2 ?? q.foot),
      turn: n(p.turn, q.turn),
    );
  }
}

/// A pose, how long the figure takes to reach it, and what to do meanwhile.
typedef Beat = (Pose pose, double seconds, String cue);

enum PropKind { bench, bar, cable, box, wall, pad, wheel }

@immutable
class Prop {
  /// A flat pad from [x] to [w] with its top at [y].
  const Prop.bench(this.x, this.w, this.y) : kind = PropKind.bench, h = 0;
  /// A pad between two points, such as an incline bench.
  const Prop.pad(this.x, this.y, this.w, this.h) : kind = PropKind.pad;
  /// A fixed bar seen from its end.
  const Prop.bar(this.x, this.y) : kind = PropKind.bar, w = 0, h = 0;
  /// A cable from this point to the near hand.
  const Prop.cable(this.x, this.y) : kind = PropKind.cable, w = 0, h = 0;
  const Prop.box(this.x, this.w, this.h) : kind = PropKind.box, y = 0;
  const Prop.wall(this.x) : kind = PropKind.wall, y = 0, w = 0, h = 0;
  final PropKind kind;
  final double x, y, w, h;
}

@immutable
class Move {
  const Move(this.beats, {this.front = false, this.hold = Hold.none, this.props = const [], this.backBar = false, this.floor = true, this.oneHand = false});
  final List<Beat> beats;
  final bool front, backBar, floor, oneHand;
  final Hold hold;
  final List<Prop> props;

  /// The same movement with other equipment, one arm, or a bar on the back.
  Move variant(List<String> changes) {
    final back = changes.contains('back'), one = changes.contains('one');
    final held = changes.where((c) => c != 'back' && c != 'one');
    return Move(
      [for (final (pose, seconds, cue) in beats) (back ? pose.withArms(const Limb.body(-9, -1, 1), null) : one ? pose.withArms(pose.arm, const Limb(4, 8)) : pose, seconds, cue)],
      front: front, props: props, floor: floor, backBar: backBar || back, oneHand: oneHand || one,
      hold: back ? Hold.bar : held.isEmpty ? hold : Hold.values.byName(held.first),
    );
  }

  double get seconds => beats.fold(0, (a, b) => a + b.$2);

  /// The pose and cue at [t] seconds into the loop.
  (Pose, String) at(double t) {
    var left = t % seconds;
    for (var i = 0; i < beats.length; i++) {
      final (pose, take, cue) = beats[i];
      if (left <= take) {
        final from = beats[(i - 1 + beats.length) % beats.length].$1;
        return (Pose.lerp(from, pose, take == 0 ? 1 : Curves.easeInOutSine.transform((left / take).clamp(0, 1))), cue);
      }
      left -= take;
    }
    return (beats.last.$1, beats.last.$3);
  }
}

const _torso = 50.0, _upper = 29.0, _fore = 26.0, _thigh = 44.0, _shin = 43.0;

Offset _dir(double degrees) => Offset(math.sin(degrees * math.pi / 180), -math.cos(degrees * math.pi / 180));

/// Finds the elbow or knee between [from] and [to], and the reachable end.
(Offset, Offset) _solve(Offset from, Offset to, double l1, double l2, double side) {
  var d = to - from;
  var n = d.distance;
  if (n < .01) {
    d = const Offset(0, -1);
    n = .01;
  }
  final u = d / d.distance, r = n.clamp((l1 - l2).abs() + .5, l1 + l2 - .2);
  final along = (l1 * l1 - l2 * l2 + r * r) / (2 * r), off = math.sqrt(math.max(0, l1 * l1 - along * along));
  return (from + u * along + Offset(-u.dy, u.dx) * off * side, from + u * r);
}

class Arm {
  Arm(this.shoulder, this.elbow, this.hand);
  final Offset shoulder, elbow, hand;
}

class Leg {
  Leg(this.hip, this.knee, this.ankle, this.toe, this.heel);
  final Offset hip, knee, ankle, toe, heel;
}

/// Every joint of one solved pose.
class Figure3 {
  Figure3._(this.hip, this.mid, this.chest, this.neck, this.head, this.face, this.arms, this.legs);

  final Offset hip, mid, chest, neck, head, face;
  /// Far side first.
  final List<Arm> arms;
  final List<Leg> legs;

  factory Figure3(Pose p, {required bool front}) {
    final hip = Offset(p.x, p.y);
    final up = Offset(math.sin(p.lean * math.pi / 180), math.cos(p.lean * math.pi / 180));
    final ahead = Offset(up.dy, -up.dx);
    final chest = hip + up * _torso, mid = hip + up * (_torso * .5) - ahead * p.arch;
    final tilt = (p.lean + p.head) * math.pi / 180;
    final nod = Offset(math.sin(tilt), math.cos(tilt));
    final neck = chest + up * 4 + nod * 5, head = chest + up * 4 + nod * 18;

    Arm arm(Limb l, double side) {
      final from = front ? chest + ahead * (side * 17 * (1 - p.turn.abs() * .25)) - up * 3 : chest - up * 3 + (side < 0 ? const Offset(2, 1) : Offset.zero);
      Offset mirror(Offset o) => front ? Offset(o.dx * side, o.dy) : o;
      if (l._kind == _Kind.angles) {
        final elbow = from + mirror(_dir(l.a)) * _upper;
        return Arm(from, elbow, elbow + mirror(_dir(l.a + l.b)) * _fore);
      }
      final to = l._kind == _Kind.mix
          ? Offset.lerp(arm(l.p!, side).hand, arm(l.q!, side).hand, l.a)!
          : l._kind == _Kind.at
          ? (front ? Offset(l.a * side, l.b) : Offset(l.a, l.b) + (side < 0 ? const Offset(2, 1) : Offset.zero))
          : from + (front ? ahead * (l.a * side) : ahead * l.a) + up * l.b;
      if (front) {
        // Elbows point outwards and a little down unless the pose says otherwise.
        final one = _solve(from, to, _upper, _fore, 1), two = _solve(from, to, _upper, _fore, -1);
        final gap = one.$1 - two.$1, out = gap.dx * side - gap.dy * .5 >= 0;
        final bend = l._kind == _Kind.mix ? (l.p!.bend != 0 ? l.p!.bend : l.q!.bend) : l.bend;
        final (elbow, hand) = switch (bend) { 2 => one, 3 => side > 0 ? one : two, _ => out == (bend == 0) ? one : two };
        return Arm(from, elbow, hand);
      }
      final (elbow, hand) = _solve(from, to, _upper, _fore, l.bend == 0 ? -1.0 : l.bend);
      return Arm(from, elbow, hand);
    }

    Leg leg(Limb l, double side, double toes) {
      final from = front ? hip + ahead * (side * 9) : hip + (side < 0 ? const Offset(2, 1) : Offset.zero);
      Offset knee, ankle;
      if (l._kind == _Kind.angles) {
        Offset mirror(Offset o) => front ? Offset(o.dx * side, o.dy) : o;
        knee = from + mirror(_dir(l.a)) * _thigh;
        ankle = knee + mirror(_dir(l.a - l.b)) * _shin;
      } else {
        final to = l._kind == _Kind.mix
            ? Offset.lerp(leg(l.p!, side, toes).ankle, leg(l.q!, side, toes).ankle, l.a)!
            : front ? Offset(l.a * side, l.b) : Offset(l.a, l.b) + (side < 0 ? const Offset(2, 1) : Offset.zero);
        (knee, ankle) = _solve(from, to, _thigh, _shin, (l.bend == 0 ? 1.0 : l.bend) * (front ? side : 1));
      }
      if (front) {
        // Toes point at the viewer and slightly outwards.
        return Leg(from, knee, ankle, ankle + Offset(side * 5, -5), ankle + Offset(side * -1, -3));
      }
      final r = toes * math.pi / 180, f = Offset(math.cos(r), -math.sin(r)), down = Offset(-math.sin(r), -math.cos(r));
      return Leg(from, knee, ankle, ankle + f * 15 + down * 3.4, ankle - f * 4 + down * 3);
    }

    return Figure3._(hip, mid, chest, neck, head, front ? head : head + Offset(nod.dy, -nod.dx) * 6 - nod * 3.5,
        [arm(p.arm2 ?? p.arm, -1), arm(p.arm, 1)], [leg(p.leg2 ?? p.leg, -1, p.foot2 ?? p.foot), leg(p.leg, 1, p.foot)]);
  }

  Iterable<Offset> get points sync* {
    yield hip;
    yield chest;
    yield head;
    for (final a in arms) {
      yield a.elbow;
      yield a.hand;
    }
    for (final l in legs) {
      yield l.knee;
      yield l.ankle;
      yield l.toe;
    }
  }
}

@immutable
class CoachColors {
  const CoachColors({required this.skin, required this.skinFar, required this.top, required this.shorts, required this.shortsFar, required this.hair, required this.shoe, required this.hot, required this.steel, required this.plate, required this.prop, required this.propEdge, required this.floor});
  final Color skin, skinFar, top, shorts, shortsFar, hair, shoe, hot, steel, plate, prop, propEdge, floor;

  /// The same figure for a background of another colour.
  CoachColors on({required Color floor, required Color prop, required Color propEdge}) =>
      CoachColors(skin: skin, skinFar: skinFar, top: top, shorts: shorts, shortsFar: shortsFar, hair: hair, shoe: shoe, hot: hot, steel: steel, plate: plate, prop: prop, propEdge: propEdge, floor: floor);
}

/// The area every pose of a move fits inside, found once per move.
final _frames = <Move, Rect>{};

Rect frameOf(Move m) => _frames[m] ??= () {
      var r = Rect.zero;
      var first = true;
      void add(Offset o, double pad) {
        final b = Rect.fromCircle(center: o, radius: pad);
        r = first ? b : r.expandToInclude(b);
        first = false;
      }

      for (var t = 0.0; t < m.seconds; t += m.seconds / 24) {
        final f = Figure3(m.at(t).$1, front: m.front);
        for (final p in f.points) {
          add(p, 9);
        }
        add(f.head, 14);
        if (m.hold != Hold.none) {
          for (final a in f.arms) {
            add(a.hand, m.hold == Hold.bar || m.hold == Hold.plate ? 19 : 11);
          }
        }
      }
      if (m.floor) add(Offset(r.center.dx, 0), 2);
      for (final p in m.props) {
        switch (p.kind) {
          case PropKind.bench: add(Offset(p.x, p.y - 8), 3); add(Offset(p.w, p.y - 8), 3);
          case PropKind.pad: add(Offset(p.x, p.y), 3); add(Offset(p.w, p.h), 3);
          case PropKind.bar || PropKind.cable: add(Offset(p.x, p.y), 5);
          case PropKind.box: add(Offset(p.x, 0), 2); add(Offset(p.w, p.h), 2);
          case PropKind.wall: add(Offset(p.x, r.center.dy), 5);
          case PropKind.wheel: break;
        }
      }
      return r;
    }();

class CoachPainter extends CustomPainter {
  CoachPainter(this.move, this.clock, this.muscles, this.c, {this.inset = const EdgeInsets.all(16)}) : super(repaint: clock);
  final Move move;
  final Animation<double> clock;
  /// Names of the main muscles, which are drawn in the highlight colour.
  final Set<String> muscles;
  final CoachColors c;
  final EdgeInsets inset;

  late Canvas _k;

  /// A limb segment that is thicker at one end.
  void _taper(Offset a, Offset b, double ra, double rb, Color color) {
    final d = b - a, n = d.distance;
    final paint = Paint()..color = color..isAntiAlias = true;
    if (n <= (ra - rb).abs()) {
      _k.drawCircle(ra > rb ? a : b, math.max(ra, rb), paint);
      return;
    }
    final base = math.atan2(d.dy, d.dx), open = math.acos(((ra - rb) / n).clamp(-1.0, 1.0));
    Offset on(Offset o, double r, double angle) => o + Offset(math.cos(angle), math.sin(angle)) * r;
    _k.drawPath(Path()..addPolygon([on(a, ra, base + open), on(b, rb, base + open), on(b, rb, base - open), on(a, ra, base - open)], true), paint);
    _k.drawCircle(a, ra, paint);
    _k.drawCircle(b, rb, paint);
  }

  bool _on(List<String> names) => names.any(muscles.contains);

  /// A muscle laid along a limb. [side] is -1 or 1 for either face of it.
  void _muscle(Offset a, Offset b, double from, double to, double r, double side, double out) {
    final d = b - a, n = Offset(-d.dy, d.dx) / math.max(d.distance, .01);
    _taper(Offset.lerp(a, b, from)! + n * out * side, Offset.lerp(a, b, to)! + n * out * side, r, r * .72, c.hot);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _k = canvas;
    final (pose, _) = move.at(clock.value * move.seconds);
    final f = Figure3(pose, front: move.front);
    final frame = frameOf(move);
    final room = inset.deflateRect(Offset.zero & size);
    final s = math.min(math.min(room.width / frame.width, room.height / frame.height), room.height / 120);
    canvas.save();
    // Wide moves sit on the same floor line as tall ones.
    canvas.translate(room.center.dx - frame.center.dx * s, move.floor ? math.min(room.bottom, room.center.dy + frame.height * s / 2) + frame.top * s : room.center.dy + frame.center.dy * s);
    canvas.scale(s, -s);
    final left = (room.left - size.width - room.center.dx) / s + frame.center.dx, right = (size.width * 2 - room.center.dx) / s + frame.center.dx;
    if (move.floor) {
      canvas.drawRect(Rect.fromLTRB(left, -400, right, 0), Paint()..color = c.floor);
      final low = f.points.fold<(double, double)>((1e9, -1e9), (a, p) => p.dy < 34 ? (math.min(a.$1, p.dx), math.max(a.$2, p.dx)) : a);
      if (low.$2 >= low.$1 && f.points.any((p) => p.dy < 15)) {
        canvas.drawOval(Rect.fromLTRB(low.$1 - 12, -4.5, low.$2 + 12, 1.5), Paint()..color = const Color(0x2E000000));
      }
    }
    _props(f, behind: true);
    move.front ? _front(f, pose) : _side(f);
    _props(f, behind: false);
    canvas.restore();
  }

  void _props(Figure3 f, {required bool behind}) {
    final pad = Paint()..color = c.prop, edge = Paint()..color = c.propEdge;
    for (final p in move.props) {
      if (behind) {
        switch (p.kind) {
          case PropKind.bench:
            for (final x in [p.x + 9, p.w - 9]) {
              _k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - 2, 0, x + 2, p.y - 4), const Radius.circular(1)), edge);
              _k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - 8, 0, x + 8, 3), const Radius.circular(1.5)), edge);
            }
            _k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(p.x, p.y - 8, p.w, p.y), const Radius.circular(3.5)), pad);
          case PropKind.pad:
            _k.drawLine(Offset(p.x, p.y), Offset(p.w, p.h), Paint()..color = c.prop..strokeWidth = 7..strokeCap = StrokeCap.round);
          case PropKind.box:
            _k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(p.x, 0, p.w, p.h), const Radius.circular(3)), pad);
            _k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(p.x, p.h - 4, p.w, p.h), const Radius.circular(2)), edge);
          case PropKind.wall:
            _k.drawRect(Rect.fromLTRB(p.x, 0, p.x + 400, 400), pad);
          case PropKind.cable:
            _k.drawLine(Offset(p.x, p.y), f.arms.last.hand, Paint()..color = c.steel..strokeWidth = 1.4);
            _k.drawCircle(Offset(p.x, p.y), 5, edge);
          case PropKind.bar || PropKind.wheel:
            break;
        }
      }
      if (p.kind == PropKind.bar) {
        if (move.front && behind) {
          _k.drawLine(Offset(p.x - 70, p.y), Offset(p.x + 70, p.y), Paint()..color = c.steel..strokeWidth = 4..strokeCap = StrokeCap.round);
        } else if (!move.front && !behind) {
          _k.drawCircle(Offset(p.x, p.y), 3.6, Paint()..color = c.steel);
        }
      }
    }
  }

  void _legShape(Leg l, {required bool near}) {
    final skin = near ? c.skin : c.skinFar;
    _taper(l.knee, l.ankle, 6.2, 3.7, skin);
    // Calf.
    final d = l.ankle - l.knee, n = Offset(-d.dy, d.dx) / math.max(d.distance, .01);
    if (!move.front) _taper(l.knee + d * .18 - n * 1.8, l.knee + d * .48 - n * 1.6, 5.2, 4, skin);
    _taper(l.heel, l.toe, 3.6, 3.1, near ? c.shoe : Color.lerp(c.shoe, c.skinFar, .45)!);
    _taper(l.hip, l.knee, 10, 6.4, skin);
    _taper(l.hip, Offset.lerp(l.hip, l.knee, .62)!, 10.6, 8.6, near ? c.shorts : c.shortsFar);
  }

  void _armShape(Arm a, {required bool near}) {
    final skin = near ? c.skin : c.skinFar;
    _taper(a.shoulder, a.elbow, 6.4, 4.6, skin);
    _taper(a.elbow, a.hand, 4.7, 3.1, skin);
    _k.drawCircle(a.hand, 4, Paint()..color = skin);
  }

  void _weight(Offset at, Arm arm, {required bool near}) {
    final dark = Paint()..color = near ? c.plate : Color.lerp(c.plate, c.skinFar, .35)!, steel = Paint()..color = c.steel;
    switch (move.hold) {
      case Hold.none:
        break;
      case Hold.bar || Hold.ez:
        if (!near) return;
        final r = move.hold == Hold.ez ? 10.0 : 17.0;
        _k.drawCircle(at, r, dark);
        _k.drawCircle(at, r * .72, Paint()..color = c.steel.withValues(alpha: .35)..style = PaintingStyle.stroke..strokeWidth = 1.2);
        _k.drawCircle(at, 3.4, steel);
      case Hold.db:
        _k.drawCircle(at, 7.6, dark);
        _k.drawCircle(at, 2.6, steel);
      case Hold.kb:
        if (!near) return;
        final d = arm.hand - arm.elbow, u = d / math.max(d.distance, .01);
        _k.drawCircle(at + u * 4, 5, Paint()..color = c.plate..style = PaintingStyle.stroke..strokeWidth = 2.6);
        _k.drawCircle(at + u * 14, 8.6, dark);
      case Hold.plate:
        if (!near) return;
        _k.drawCircle(at, 14, dark);
        _k.drawCircle(at, 4, steel);
      case Hold.ball:
        if (!near) return;
        _k.drawCircle(at + const Offset(3, 0), 10, dark);
      case Hold.rope:
        _k.drawCircle(at, 3, steel);
    }
  }

  void _headShape(Figure3 f) {
    _taper(f.chest, f.neck, 6, 5.2, c.skin);
    if (_on(const ['neck'])) _taper(Offset.lerp(f.chest, f.neck, .3)!, Offset.lerp(f.neck, f.head, .35)!, 5.6, 5.2, c.hot);
    final u = f.head - f.neck, up = u / math.max(u.distance, .01);
    if (move.front) {
      _taper(f.head + up * 2, f.head - up * 5, 9.4, 7.4, c.skin);
      _k.save();
      _k.clipPath(Path()..addPolygon([f.head + up * 4 + Offset(up.dy, -up.dx) * 20, f.head + up * 4 - Offset(up.dy, -up.dx) * 20, f.head + up * 30 - Offset(up.dy, -up.dx) * 20, f.head + up * 30 + Offset(up.dy, -up.dx) * 20], true));
      _k.drawCircle(f.head + up * 2, 10, Paint()..color = c.hair);
      _k.restore();
      return;
    }
    final ahead = Offset(up.dy, -up.dx);
    _taper(f.head, f.face, 9.6, 5.6, c.skin);
    // Hair covers the top and back of the head.
    _taper(f.head + up * 3.6 - ahead * 2.6, f.head - ahead * 4.4 - up * 1, 8, 6.2, c.hair);
    _taper(f.head + up * 5 - ahead * 2, f.head + up * 5.6 + ahead * 4.2, 5.6, 3.4, c.hair);
  }

  void _side(Figure3 f) {
    final d = f.chest - f.hip, up = d / math.max(d.distance, .01), ahead = Offset(up.dy, -up.dx);
    final far = f.arms.first, near = f.arms.last, leg = f.legs.last;
    if (!move.oneHand) _weight(far.hand, far, near: false);
    _armShape(far, near: false);
    _legShape(f.legs.first, near: false);
    _headShape(f);
    // Torso, bending through the middle of the spine.
    _taper(f.hip, f.mid, 10.6, 9.6, c.top);
    _taper(f.mid, f.chest - up * 7, 9.6, 12.4, c.top);
    _taper(f.chest - up * 7, f.chest - up * 2, 12.4, 8, c.top);
    if (_on(const ['abdominals'])) _taper(f.hip + up * 7 + ahead * 5.4, f.mid + up * 8 + ahead * 6, 4.4, 4.6, c.hot);
    if (_on(const ['lower back'])) _taper(f.hip + up * 4 - ahead * 5.6, f.mid + up * 4 - ahead * 5, 4.4, 4, c.hot);
    if (_on(const ['chest'])) _taper(f.chest - up * 9 + ahead * 5.6, f.chest - up * 15 + ahead * 6, 6.2, 4.6, c.hot);
    if (_on(const ['lats', 'middle back'])) _taper(f.chest - up * 9 - ahead * 5.4, f.mid + up * 4 - ahead * 4.6, 6.2, 4, c.hot);
    if (_on(const ['traps'])) _taper(f.neck - ahead * 3.4, f.chest - up * 4 - ahead * 4.4, 3.6, 5.2, c.hot);
    _legShape(leg, near: true);
    if (_on(const ['glutes'])) _k.drawCircle(f.hip - ahead * 4.6 - up * 1.6, 7.6, Paint()..color = c.hot);
    if (_on(const ['quadriceps'])) _muscle(leg.hip, leg.knee, .3, .84, 5, 1, 3.6);
    if (_on(const ['hamstrings'])) _muscle(leg.hip, leg.knee, .32, .86, 4.8, -1, 3.6);
    if (_on(const ['adductors', 'abductors'])) _muscle(leg.hip, leg.knee, .08, .5, 6, 1, 0);
    if (_on(const ['calves'])) _muscle(leg.knee, leg.ankle, .16, .56, 4.6, -1, 2.4);
    if (move.backBar) _weight(f.chest - ahead * 8 + up * 1, near, near: true);
    _armShape(near, near: true);
    if (_on(const ['shoulders'])) _taper(near.shoulder, Offset.lerp(near.shoulder, near.elbow, .26)!, 7, 5.4, c.hot);
    if (_on(const ['biceps'])) _muscle(near.shoulder, near.elbow, .3, .86, 3.9, 1, 1.9);
    if (_on(const ['triceps'])) _muscle(near.shoulder, near.elbow, .24, .84, 3.9, -1, 1.9);
    if (_on(const ['forearms'])) _muscle(near.elbow, near.hand, .12, .7, 4.2, 1, 0);
    if (!move.backBar) _weight(near.hand, near, near: true);
  }

  void _front(Figure3 f, Pose pose) {
    final d = f.chest - f.hip, up = d / math.max(d.distance, .01), across = Offset(up.dy, -up.dx);
    for (final l in f.legs) {
      _legShape(l, near: true);
      if (_on(const ['quadriceps'])) _muscle(l.hip, l.knee, .3, .84, 5, 1, 0);
      if (_on(const ['adductors', 'abductors', 'glutes'])) {
        final out = _on(const ['adductors']) ? -1.0 : 1.0, side = l.hip.dx >= f.hip.dx ? 1.0 : -1.0;
        _muscle(l.hip, l.knee, .04, .46, 4.8, side * out, 4);
      }
      if (_on(const ['calves'])) _muscle(l.knee, l.ankle, .12, .5, 4, 1, 0);
    }
    final barred = move.hold == Hold.bar || move.hold == Hold.ez;
    if (barred && move.backBar) _frontBar(f);
    _headShape(f);
    final w = 1 - pose.turn.abs() * .22;
    for (final side in const [-1.0, 1.0]) {
      _taper(f.hip + across * 5 * side, f.mid + across * 5.5 * side, 8.6, 8, c.top);
      _taper(f.mid + across * 5.5 * side, f.chest - up * 9 + across * 9 * side * w, 8, 9.4, c.top);
      _taper(f.chest - up * 9 + across * 9 * side * w, f.chest - up * 1 + across * 9 * side * w, 9.4, 5, c.top);
    }
    _taper(f.mid, f.chest - up * 8, 9, 11, c.top);
    if (_on(const ['abdominals'])) {
      for (var i = 0; i < 3; i++) {
        for (final side in const [-1.0, 1.0]) {
          _k.drawCircle(f.hip + up * (9.0 + i * 8.5) + across * 4.2 * side, 3.5, Paint()..color = c.hot);
        }
      }
    }
    for (final side in const [-1.0, 1.0]) {
      if (_on(const ['chest'])) _taper(f.chest - up * 12 + across * 5.4 * side * w, f.chest - up * 10 + across * 10 * side * w, 5, 5.4, c.hot);
      if (_on(const ['traps'])) _taper(f.neck - up * 1 + across * 3 * side, f.chest - up * 1 + across * 12 * side, 3, 3.4, c.hot);
      if (_on(const ['lats', 'middle back'])) _taper(f.chest - up * 13 + across * 14 * side * w, f.mid + across * 10 * side, 4.4, 2.6, c.hot);
    }
    for (final a in f.arms) {
      final side = a.shoulder.dx >= f.chest.dx ? 1.0 : -1.0;
      _armShape(a, near: true);
      if (_on(const ['shoulders'])) _taper(a.shoulder, Offset.lerp(a.shoulder, a.elbow, .26)!, 7, 5.4, c.hot);
      if (_on(const ['biceps'])) _muscle(a.shoulder, a.elbow, .3, .86, 3.6, side, 0);
      if (_on(const ['triceps'])) _muscle(a.shoulder, a.elbow, .3, .86, 3.6, side, 1.6);
      if (_on(const ['forearms'])) _muscle(a.elbow, a.hand, .12, .7, 4, 1, 0);
      if (!barred && !(move.oneHand && a == f.arms.first)) _weight(a.hand, a, near: true);
    }
    if (barred && !move.backBar) _frontBar(f);
  }

  void _frontBar(Figure3 f) {
    final a = move.backBar ? f.chest + const Offset(-20, 2) : f.arms.first.hand, b = move.backBar ? f.chest + const Offset(20, 2) : f.arms.last.hand;
    final u = (b - a) / math.max((b - a).distance, .01), m = (a + b) / 2;
    final l = m - u * 62, r = m + u * 62;
    _k.drawLine(l, r, Paint()..color = c.steel..strokeWidth = 2.6..strokeCap = StrokeCap.round);
    for (final end in [l + u * 6, r - u * 6]) {
      _k.drawLine(end + Offset(-u.dy, u.dx) * 15, end - Offset(-u.dy, u.dx) * 15, Paint()..color = c.plate..strokeWidth = 6.5..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(CoachPainter o) => o.move != move || o.c != c || o.muscles != muscles;
}
