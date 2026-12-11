import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/dates.dart';
import '../data/exercise_library.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'motion.dart';

/// The pieces that give each look its character: photos, tiles and gauges.

/// Maps light and dark parts of a photo onto two colours.
ColorFilter duotone(Color dark, Color light, {double gain = 1}) {
  // A little gain keeps the highlights bright after tinting.
  List<double> row(double d, double l) => [(l - d) * .299 * gain, (l - d) * .587 * gain, (l - d) * .114 * gain, 0, d * 255];
  return ColorFilter.matrix([...row(dark.r, light.r), ...row(dark.g, light.g), ...row(dark.b, light.b), 0, 0, 0, 1, 0]);
}

const _focus = {'chest': Alignment(.15, 0), 'core': Alignment(.25, 1), 'full': Alignment(-.12, -.2), 'legs': Alignment(.35, -.1), 'push': Alignment(-.2, -.3), 'stretch': Alignment(.15, 0), 'welcome': Alignment(.2, -.6), 'cardio': Alignment(0, -.2)};

/// The photo that suits a workout, from its name and the muscles it trains.
String coverFor(String name, Iterable<String?> groups) {
  final n = name.toLowerCase();
  if (n.contains('full')) return 'full';
  if (n.contains('push')) return 'push';
  if (n.contains('leg') || n.contains('lower')) return 'legs';
  if (n.contains('pull')) return 'back';
  if (n.contains('stretch') || n.contains('mobility')) return 'stretch';
  final count = <String, int>{};
  for (final g in groups) {
    final key = switch (g) {
      'chest' || 'back' || 'shoulders' || 'core' || 'glutes' => g!,
      'biceps' || 'triceps' || 'forearms' => 'arms',
      'quads' || 'hamstrings' || 'calves' || 'hips' => 'legs',
      _ => 'full',
    };
    count[key] = (count[key] ?? 0) + 1;
  }
  if (count.isEmpty) return 'full';
  final top = count.entries.reduce((a, b) => b.value > a.value ? b : a);
  return top.value * 2 < groups.length ? 'full' : top.key;
}

String coverForDay(ProgramDay day, ExerciseLibrary? library) => coverFor(day.name, day.items.map((i) => library?.byId[i.exerciseId]?.group));

/// A bundled photo, tinted in the light look and left natural in the dark one.
/// [fade] is the colour it melts into at the bottom.
class Cover extends StatelessWidget {
  const Cover(this.name, {this.fade, this.fadeFrom = .35, this.shade = false, super.key});
  final String name;
  final Color? fade;
  final double fadeFrom;
  /// Darkens the top so a status bar and header stay readable.
  final bool shade;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final image = Image.asset('assets/covers/$name.webp', fit: BoxFit.cover, alignment: _focus[name] ?? Alignment.center, excludeFromSemantics: true, gaplessPlayback: true,
        errorBuilder: (_, __, ___) => ColoredBox(color: c.heroDeep));
    return Stack(fit: StackFit.expand, children: [
      c.web
          ? ColorFiltered(colorFilter: duotone(const Color(0xFF070A1F), Color.lerp(c.plate.color, Colors.white, c.plate == Plate.yellow ? 0 : .22)!, gain: 1.35), child: image)
          : c.dark ? image : ColorFiltered(colorFilter: duotone(const Color(0xFF1B0560), const Color(0xFFA68AFF), gain: 1.7), child: image),
      if (shade)
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB0000000), Color(0x00000000)], stops: [0, .42]))),
      if (fade != null)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [fade!.withValues(alpha: 0), fade!.withValues(alpha: .72), fade!], stops: [fadeFrom, fadeFrom + (1 - fadeFrom) * .55, 1]),
          ),
        ),
    ]);
  }
}

/// Sets the colour of the clock and the phone's navigation buttons to suit what
/// is drawn behind them. The innermost one at each edge of the screen wins.
class SystemBars extends StatelessWidget {
  const SystemBars({required this.light, this.solid = false, required this.child, super.key});
  final bool light;
  /// Whether the bottom edge is one plain colour. Where a list scrolls there
  /// instead, Android puts a soft backing behind its three buttons.
  final bool solid;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final icons = light ? Brightness.light : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent, statusBarIconBrightness: icons, statusBarBrightness: light ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent, systemNavigationBarDividerColor: Colors.transparent, systemNavigationBarIconBrightness: icons, systemNavigationBarContrastEnforced: !solid,
      ),
      child: child,
    );
  }
}

/// The top of a page that is about one thing: its photo, title and actions.
class PhotoHeader extends StatelessWidget {
  const PhotoHeader({required this.photo, required this.title, this.sub, this.actions = const [], this.child, super.key});
  final String photo, title;
  final String? sub;
  final List<Widget> actions;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.c, side = ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(0.0, 2000.0);
    return SystemBars(light: true, child: ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(c.dark || c.web ? 0 : 30)),
      child: Stack(children: [
        Positioned.fill(child: Cover(photo, fade: c.dark && !c.web ? c.bg : c.heroDeep, fadeFrom: .2, shade: true)),
        Padding(
          padding: EdgeInsets.fromLTRB(Gap.page + side, MediaQuery.paddingOf(context).top + Gap.s, Gap.page + side, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              StageButton('Back', icon: Icons.arrow_back_rounded, onTap: () => Navigator.maybePop(context)),
              const Spacer(),
              for (final a in actions) ...[const SizedBox(width: Gap.s), a],
            ]),
            const SizedBox(height: 120),
            Semantics(header: true, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: context.display(title.length > 16 ? 40 : 52, color: Colors.white)))),
            if (sub != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sub!, style: context.t.bodyMedium?.copyWith(color: Colors.white))),
            if (child != null) Padding(padding: const EdgeInsets.only(top: Gap.l), child: child),
          ]),
        ),
      ]),
    ));
  }
}

/// The strong block of colour at the top of a screen. The dark look lays a
/// photo under the red.
class HeroBlock extends StatelessWidget {
  const HeroBlock({required this.child, this.photo = 'full', this.padding = const EdgeInsets.all(22), super.key});
  final Widget child;
  final String photo;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.hero),
      child: Stack(children: [
        Positioned.fill(child: ColoredBox(color: c.hero)),
        if (c.dark && !c.web)
          Positioned.fill(
            child: ExcludeSemantics(
              child: ColorFiltered(
                colorFilter: duotone(const Color(0xFF8E0C1B), const Color(0xFFDA1A30)),
                child: Image.asset('assets/covers/$photo.webp', fit: BoxFit.cover, alignment: const Alignment(0, -.2), errorBuilder: (_, __, ___) => const SizedBox()),
              ),
            ),
          ),
        Padding(padding: padding, child: SizedBox(width: double.infinity, child: child)),
      ]),
    );
  }
}

ButtonStyle popButton(BuildContext context) => FilledButton.styleFrom(backgroundColor: context.c.pop, foregroundColor: context.c.onPop, disabledBackgroundColor: context.c.pop.withValues(alpha: .5), disabledForegroundColor: context.c.onPop);
ButtonStyle photoButton(BuildContext context) => FilledButton.styleFrom(backgroundColor: context.c.photoButton, foregroundColor: context.c.onPhotoButton);
/// A quiet button on the strong block.
ButtonStyle onHeroButton(BuildContext context) => OutlinedButton.styleFrom(foregroundColor: context.c.onHero, backgroundColor: context.c.onHero.withValues(alpha: .18), disabledForegroundColor: context.c.onHero.withValues(alpha: .55), side: BorderSide.none);

/// On the website, raises what the mouse is over on a solid edge.
class Lift extends StatefulWidget {
  const Lift({required this.child, this.on = true, this.radius, super.key});
  final Widget child;
  final bool on;
  final double? radius;
  @override
  State<Lift> createState() => _LiftState();
}

class _LiftState extends State<Lift> {
  bool _over = false;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (!c.web || !widget.on) return widget.child;
    return MouseRegion(
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        transform: Matrix4.translationValues(0, _over ? -5 : 0, 0),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.radius ?? Corner.tile), boxShadow: [BoxShadow(color: (c.dark ? Colors.black : c.ink).withValues(alpha: _over ? .9 : 0), offset: Offset(0, _over ? 6 : 0))]),
        child: widget.child,
      ),
    );
  }
}

/// A coloured square that answers one question and opens its details.
class Tile extends StatelessWidget {
  const Tile({required this.index, required this.child, this.onTap, this.label, super.key});
  /// Picks the colour, so neighbours differ.
  final int index;
  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Lift(on: onTap != null, child: Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: label != null,
      onTap: label == null ? null : onTap,
      child: Material(
        color: c.tiles[index % c.tiles.length],
        borderRadius: BorderRadius.circular(Corner.tile),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(18), child: child)),
      ),
    ));
  }
}

/// Two tiles side by side with equal heights, stacked when text is very large.
class TilePair extends StatelessWidget {
  const TilePair(this.a, this.b, {super.key});
  final Widget a, b;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1.45) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [IntrinsicHeight(child: a), const SizedBox(height: Gap.m), IntrinsicHeight(child: b)]);
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: a), const SizedBox(width: Gap.m), Expanded(child: b)]));
  }
}

/// Story-style progress: one bar for each part, filled as it is finished.
class Segments extends StatelessWidget {
  const Segments({required this.parts, required this.label, this.on, this.off, this.height = 6, this.current, super.key});
  Segments.count(int done, int total, {required this.label, this.on, this.off, this.height = 6, super.key})
      : parts = total > 24 ? [total == 0 ? 0 : done / total] : [for (var i = 0; i < total; i++) i < done ? 1 : 0], current = null;
  /// How full each bar is, from 0 to 1.
  final List<double> parts;
  final String label;
  final Color? on, off;
  final double height;
  final int? current;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context), c = context.c;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Row(children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) SizedBox(width: parts.length > 12 ? 3 : 5),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(height),
                child: SizedBox(
                  height: height,
                  child: Stack(fit: StackFit.expand, children: [
                    ColoredBox(color: off ?? c.sunken),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: parts[i].clamp(0, 1).toDouble()),
                      duration: still ? Duration.zero : const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: v, child: ColoredBox(color: on ?? c.fill)),
                    ),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Seven bars for the week. Trained days stand tall and today is outlined.
class WeekBars extends StatelessWidget {
  const WeekBars({required this.days, required this.today, this.height = 56, this.on, this.off, this.ink, super.key});
  final Set<String> days;
  final DateTime today;
  final double height;
  final Color? on, off, ink;

  @override
  Widget build(BuildContext context) {
    final c = context.c, monday = mondayOf(today), text = ink ?? c.onTile;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Builder(builder: (context) {
            final day = addDays(monday, i), trained = days.contains(dayKey(day)), now = daysBetween(day, today) == 0;
            return Semantics(
              label: '${weekdayNames[i]}, ${trained ? 'trained' : day.isAfter(today) ? 'to come' : now ? 'today' : 'rest'}',
              excludeSemantics: true,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  height: trained ? height : now ? height * .62 : 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  constraints: const BoxConstraints(maxWidth: 22),
                  decoration: BoxDecoration(
                    color: trained ? on ?? (c.dark ? c.fill : c.onTile) : now ? null : off ?? (c.dark ? c.line : c.onTile.withValues(alpha: .22)),
                    border: now && !trained ? Border.all(color: on ?? (c.dark ? c.accent : c.onTile), width: 2) : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 5),
                Text(weekdayNames[i].substring(0, 1), textScaler: TextScaler.noScaling, style: context.t.labelSmall?.copyWith(color: text.withValues(alpha: now ? 1 : .78), fontWeight: now ? FontWeight.w800 : null)),
              ]),
            );
          }),
        ),
    ]);
  }
}

/// A half circle that fills up, with a figure inside it.
class Gauge extends StatelessWidget {
  const Gauge({required this.value, required this.color, required this.track, required this.child, this.width = 132, super.key});
  final double value, width;
  final Color color, track;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => CustomPaint(
          painter: _GaugePainter(v, color, track),
          child: ConstrainedBox(constraints: BoxConstraints.tightFor(width: width, height: width * .56), child: Align(alignment: const Alignment(0, .92), child: child)),
        ),
        child: child,
      );
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.v, this.color, this.track);
  final double v;
  final Color color, track;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .11, r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.width - w);
    Paint p(Color c) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round;
    canvas.drawArc(r, math.pi, math.pi, false, p(track));
    if (v > 0) canvas.drawArc(r, math.pi, math.pi * v, false, p(color));
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.v != v || o.color != color || o.track != track;
}

/// An icon on a small tinted square, used at the start of rows.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {this.tone = 0, super.key});
  final IconData icon;
  final int tone;
  static const _plates = [Plate.red, Plate.blue, Plate.yellow, Plate.green];
  static const _tints = [Color(0xFFD8CCFA), Color(0xFFD3F3E5), Color(0xFFFFE0D1), Color(0xFFFFE0EC), Color(0xFFFFF0BD)];
  @override
  Widget build(BuildContext context) => context.c.web
      ? Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: _plates[tone % 4].color, borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, size: 22, color: _plates[tone % 4].on),
        )
      : Container(
        width: 42, height: 42,
        decoration: BoxDecoration(color: context.c.dark ? context.c.sunken : _tints[tone % _tints.length], borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, size: 22, color: context.c.dark ? context.c.accent : context.c.ink),
      );
}
