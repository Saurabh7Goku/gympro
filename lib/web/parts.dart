import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/dates.dart';
import '../data/moves.dart';
import '../theme/app_theme.dart';
import '../ui/coach.dart';
import '../ui/motion.dart';

/// Parts that only the website uses.

/// Pages that need the whole window instead of a side panel.
abstract interface class FullPage {}

/// What a section of the website looks like: its lift, and the moment it was
/// opened, which its header and cards move to.
class BandScope extends InheritedWidget {
  const BandScope({required this.move, required this.muscles, required this.enter, required super.child, super.key});
  final String move;
  final Set<String> muscles;
  final Animation<double> enter;
  static BandScope? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<BandScope>();
  @override
  bool updateShouldNotify(BandScope old) => false;
}

/// A section of the website: a band in its plate colour with a lifter on it,
/// and the content standing across the lower edge.
class BandPage extends StatelessWidget {
  const BandPage({required this.title, this.sub, this.actions = const [], required this.children, this.side = const [], this.maxWidth = 1240, this.controller, super.key});
  final String title;
  final String? sub;
  final List<Widget> actions, children, side;
  final double maxWidth;
  final ScrollController? controller;

  static const _overlap = 64.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final c = context.c, two = side.isNotEmpty && box.maxWidth >= 860, width = math.min(box.maxWidth - 48, 1240.0);
        final edge = (box.maxWidth - width) / 2, band = box.maxWidth < 700 ? 210.0 : 304.0;
        Widget column(List<Widget> list, int from) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, w) in list.indexed) Rise(index: i + from, child: w)]);
        return ListView(controller: controller, padding: const EdgeInsets.only(bottom: 64), children: [
          Stack(children: [
            Positioned(left: 0, right: 0, top: 0, height: band, child: _Band(title: title, sub: sub, actions: actions, edge: edge, overlap: _overlap, ground: two ? 20 : _overlap)),
            Padding(
              padding: EdgeInsets.fromLTRB(edge, band - _overlap, edge, 0),
              child: two
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 7, child: column(children, 0)),
                      const SizedBox(width: 28),
                      Expanded(flex: 5, child: Padding(padding: const EdgeInsets.only(top: _overlap), child: column(side, 2))),
                    ])
                  : column([...children, ...side], 0),
            ),
          ]),
          SizedBox(width: 1, child: ColoredBox(color: c.bg)),
        ]);
      });
}

class _Band extends StatelessWidget {
  const _Band({required this.title, required this.sub, required this.actions, required this.edge, required this.overlap, required this.ground});
  final String title;
  final String? sub;
  final List<Widget> actions;
  final double edge, overlap;
  /// Where the lifter stands, up from the lower edge of the band.
  final double ground;

  @override
  Widget build(BuildContext context) {
    final p = context.c.plate, scope = BandScope.maybeOf(context), wide_ = MediaQuery.sizeOf(context).width >= 1000;
    final enter = scope?.enter ?? const AlwaysStoppedAnimation(1.0);
    return ColoredBox(
      color: p.color,
      child: Stack(children: [
        Positioned(left: 0, right: 0, bottom: 0, height: ground + (wide_ ? 34 : -42), child: ColoredBox(color: p.deep)),
        if (scope != null && wide_)
          Positioned(
            right: edge + 10, bottom: ground, width: 360, top: 14,
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: enter,
                builder: (context, child) => Transform.translate(offset: Offset(160 * (1 - Curves.easeOutCubic.transform(enter.value)), 0), child: child),
                child: Lifter(scope.move, scope.muscles),
              ),
            ),
          ),
        Positioned(
          left: edge, right: edge + (wide_ ? 380 : 0), top: 0, bottom: overlap + 18,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Flexible(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(
                  header: true,
                  label: title,
                  excludeSemantics: true,
                  child: AnimatedBuilder(
                    animation: enter,
                    builder: (context, _) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomLeft,
                      // The title is narrow when the section opens and spreads to full width.
                      child: Text(title, textScaler: TextScaler.noScaling, maxLines: 1, style: wide(wide_ ? 82 : 52, color: p.on, width: (56 + 52 * Curves.easeOutBack.transform(enter.value)).clamp(50, 130))),
                    ),
                  ),
                ),
                if (sub != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(sub!, style: context.t.titleMedium?.copyWith(color: p.on))),
              ]),
            ),
            if (actions.isNotEmpty) IconTheme.merge(data: IconThemeData(color: p.on), child: IconButtonTheme(data: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: p.on, minimumSize: const Size(48, 48))), child: Padding(padding: const EdgeInsets.only(left: 20, bottom: 8), child: Row(children: actions)))),
          ]),
        ),
      ]),
    );
  }
}

/// The app's exercise figure, repeating one lift.
class Lifter extends StatefulWidget {
  const Lifter(this.move, this.muscles, {this.plate, super.key});
  final String move;
  final Set<String> muscles;
  final Plate? plate;
  @override
  State<Lifter> createState() => _LifterState();
}

class _LifterState extends State<Lifter> with SingleTickerProviderStateMixin {
  late final Move _move = moveFor(widget.move)!;
  late final AnimationController _clock = AnimationController(vsync: this, duration: Duration(milliseconds: (_move.seconds * 1000).round()));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _clock.stop() : _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: CoachPainter(_move, _clock, widget.muscles, plateCoach(widget.plate ?? context.c.plate, ground: false), inset: const EdgeInsets.fromLTRB(0, 0, 0, 4))));
}

/// Tells what is inside whether the mouse is over it.
class HoverArea extends StatefulWidget {
  const HoverArea({required this.builder, super.key});
  final Widget Function(bool over) builder;
  @override
  State<HoverArea> createState() => _HoverAreaState();
}

class _HoverAreaState extends State<HoverArea> {
  bool _over = false;
  @override
  Widget build(BuildContext context) => MouseRegion(onEnter: (_) => setState(() => _over = true), onExit: (_) => setState(() => _over = false), child: widget.builder(_over));
}

/// A still figure that does its exercise while [over] is set.
class HoverLifter extends StatefulWidget {
  const HoverLifter(this.move, this.at, this.muscles, this.colors, {required this.over, super.key});
  final bool over;
  final Move move;
  final double at;
  final Set<String> muscles;
  final CoachColors colors;
  @override
  State<HoverLifter> createState() => _HoverLifterState();
}

class _HoverLifterState extends State<HoverLifter> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this, value: widget.at, duration: Duration(milliseconds: (widget.move.seconds * 1000).round()));

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HoverLifter old) {
    super.didUpdateWidget(old);
    if (old.over == widget.over || MediaQuery.disableAnimationsOf(context)) return;
    if (widget.over) {
      _clock.repeat();
    } else if (_clock.value <= widget.at) {
      _clock.animateTo(widget.at);
    } else {
      // Finishes the repetition, then rests in the pose it started from.
      _clock.forward().then((_) {
        if (!mounted) return;
        _clock.value = 0;
        _clock.animateTo(widget.at);
      });
    }
  }

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.infinite, painter: CoachPainter(widget.move, _clock, widget.muscles, widget.colors, inset: const EdgeInsets.fromLTRB(8, 12, 8, 7)));
}

/// Moves up into place, a little after the one before it.
class Rise extends StatelessWidget {
  const Rise({required this.index, required this.child, super.key});
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final enter = BandScope.maybeOf(context)?.enter;
    if (enter == null) return child;
    return AnimatedBuilder(
      animation: enter,
      builder: (context, child) {
        final t = ((enter.value - math.min(index, 6) * .07) / .55).clamp(0.0, 1.0);
        return Transform.translate(offset: Offset(0, 70 * (1 - Curves.easeOutCubic.transform(t))), child: child);
      },
      child: child,
    );
  }
}

/// Counts up to the number inside [value] the first time it is shown, and on
/// to the new one when it changes.
class CountUp extends StatefulWidget {
  const CountUp._(this.value, this.build_);
  final String value;
  final Widget Function(String) build_;

  static final _number = RegExp(r'^(\D*)([\d,]+)(\.\d+)?(.*)$');
  static Widget wrap(BuildContext context, String value, Widget Function(String) build) {
    final m = _number.firstMatch(value);
    return !context.c.web || MediaQuery.disableAnimationsOf(context) || m == null || m[4]!.startsWith(':') ? build(value) : CountUp._(value, build);
  }

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> {
  @override
  Widget build(BuildContext context) {
    final m = CountUp._number.firstMatch(widget.value)!;
    final end = double.parse('${m[2]!.replaceAll(',', '')}${m[3] ?? ''}'), places = math.max(0, (m[3] ?? '').length - 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: end),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutQuart,
      builder: (_, v, __) => widget.build_(v == end ? widget.value : '${m[1]}${places > 0 ? v.toStringAsFixed(places) : m[2]!.contains(',') || v >= 1000 ? grouped(v) : '${v.round()}'}${m[4]}'),
    );
  }
}

/// A page over the one you were on. It comes in from the right, and Escape or
/// a click beside it goes back.
class PanelRoute<T> extends PageRoute<T> {
  PanelRoute(this.page, {required this.full});
  final Widget page;
  final bool full;

  @override
  bool get opaque => full;
  @override
  bool get barrierDismissible => !full;
  @override
  Color? get barrierColor => full ? null : const Color(0xA60A0D24);
  @override
  String? get barrierLabel => 'Close';
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    if (full) return CallbackShortcuts(bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.maybePop(context)}, child: Focus(autofocus: true, child: page));
    final media = MediaQuery.of(context), width = math.min(720.0, media.size.width * .62);
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(width: width, child: MediaQuery(data: media.copyWith(size: Size(width, media.size.height)), child: ClipRRect(borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)), child: page))),
    );
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final t = CurvedAnimation(parent: animation, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
    if (!full) return SlideTransition(position: Tween(begin: const Offset(.62, 0), end: Offset.zero).animate(t), child: FadeTransition(opacity: CurvedAnimation(parent: animation, curve: const Interval(0, .3)), child: child));
    return FadeTransition(opacity: CurvedAnimation(parent: animation, curve: const Interval(0, .5)), child: SlideTransition(position: Tween(begin: const Offset(0, .05), end: Offset.zero).animate(t), child: child));
  }
}

/// A question or short form in the middle of the window.
Future<T?> showCard<T>(BuildContext context, {required String title, String? about, required Widget child, double maxWidth = 560}) {
  final theme = Theme.of(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0xA60A0D24),
    transitionDuration: const Duration(milliseconds: 280),
    transitionBuilder: (context, a, _, child) => MediaQuery.disableAnimationsOf(context)
        ? child
        : FadeTransition(opacity: CurvedAnimation(parent: a, curve: const Interval(0, .5)), child: SlideTransition(position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn)), child: child)),
    pageBuilder: (context, _, __) => Theme(
      data: theme,
      child: Builder(builder: (context) {
        final media = MediaQuery.of(context), width = math.min(maxWidth, media.size.width - 48);
        return Padding(
          padding: media.viewInsets + const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width),
              child: Material(
                color: context.c.bg,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: MediaQuery(
                  data: media.copyWith(size: Size(width, media.size.height), padding: EdgeInsets.zero),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ColoredBox(
                      color: context.c.plate.color,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 12, 18),
                        child: Row(children: [
                          Expanded(child: Semantics(header: true, child: Text(title, style: context.t.headlineSmall?.copyWith(color: context.c.plate.on)))),
                          IconButton(tooltip: 'Close', color: context.c.plate.on, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                        ]),
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          if (about != null) Padding(padding: const EdgeInsets.only(bottom: Gap.l), child: Text(about, style: context.t.bodyMedium?.copyWith(color: context.c.muted))),
                          child,
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      }),
    ),
  );
}

/// The GymPro mark: a G made from a weight plate.
class PlateMark extends StatelessWidget {
  const PlateMark({this.size = 34, this.color = Colors.white, super.key});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(color));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .25, r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = w;
    canvas.drawArc(r, -math.pi * .22, -math.pi * 1.78, false, p);
    canvas.drawRect(Rect.fromLTRB(size.width * .5, size.height / 2 - w * .42, size.width - .5, size.height / 2 + w * .42), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter o) => o.color != color;
}
