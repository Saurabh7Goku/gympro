import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../data/exercise_library.dart';
import '../data/moves.dart';
import '../theme/app_theme.dart';
import 'coach.dart';
import 'look.dart';

/// The figure on a plate-coloured background, as on the website's front page.
CoachColors plateCoach(Plate p, {bool ground = true}) => CoachColors(
    skin: const Color(0xFFB9774F), skinFar: const Color(0xFF8C5637), top: Colors.white, shorts: const Color(0xFF0E1230), shortsFar: const Color(0xFF070A1F), hair: const Color(0xFF0E1230), shoe: Colors.white,
    hot: p == Plate.yellow ? Plate.red.color : Plate.yellow.color, steel: const Color(0xFFB9C2D6), plate: const Color(0xFF0E1230), prop: Color.lerp(p.deep, const Color(0xFF0E1230), .35)!, propEdge: Color.lerp(p.deep, const Color(0xFF0E1230), .55)!, floor: ground ? p.deep : Colors.transparent);

CoachColors coachColors(Look c) => c.web
    ? plateCoach(c.plate)
    : c.dark
    ? const CoachColors(
        skin: Color(0xFFCB8D68), skinFar: Color(0xFF8F5F45), top: Color(0xFFF1E9E9), shorts: Color(0xFF85706F), shortsFar: Color(0xFF5E4E4D), hair: Color(0xFF0C0707), shoe: Color(0xFFFFFFFF),
        hot: Color(0xFFFF2E45), steel: Color(0xFFC4B5B6), plate: Color(0xFF0D0808), prop: Color(0xFF65504F), propEdge: Color(0xFF816968), floor: Color(0xFF3D2D2E))
    : const CoachColors(
        skin: Color(0xFFCB8D68), skinFar: Color(0xFFA06A4C), top: Color(0xFF5A2BE8), shorts: Color(0xFF1D1140), shortsFar: Color(0xFF120A2B), hair: Color(0xFF1D1140), shoe: Color(0xFFFFFFFF),
        hot: Color(0xFFFF6A21), steel: Color(0xFF8A80A8), plate: Color(0xFF2B2147), prop: Color(0xFFB09DEB), propEdge: Color(0xFF8E7BD0), floor: Color(0xFFCFC1F8));

Color coachBackdrop(Look c) => c.web ? c.plate.color : c.dark ? const Color(0xFF2A1F20) : const Color(0xFFE4DCFB);

/// Shows how an exercise moves: the filmed clip when there is one, otherwise
/// an animated figure with the working muscles lit up. Where both exist the
/// person can switch. Fills whatever space it is given.
class ExerciseMotion extends StatefulWidget {
  const ExerciseMotion(this.exercise, {this.leading, this.fade, this.trailing = const [], super.key});
  final Exercise exercise;
  /// Sits at the top left, level with the speed and pause buttons.
  final Widget? leading;
  final List<Widget> trailing;
  /// Colour a clip melts into at its lower edge.
  final Color? fade;
  @override
  State<ExerciseMotion> createState() => _ExerciseMotionState();
}

class _ExerciseMotionState extends State<ExerciseMotion> with SingleTickerProviderStateMixin {
  VideoPlayerController? _video;
  late final AnimationController _clock = AnimationController(vsync: this);
  late Set<String> _muscles = widget.exercise.primary.toSet();
  bool _playing = true, _slow = false, _started = false, _figure = false, _shown = true;

  Move? get _move => moveFor(widget.exercise.move);
  bool get _film => _video != null && !_figure;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another page on top pauses the clip as well as the animation.
    final shown = TickerMode.valuesOf(context).enabled;
    if (_started) {
      if (shown != _shown) {
        _shown = shown;
        _apply();
      }
      return;
    }
    _started = true;
    _shown = shown;
    // People who ask for less motion start paused and can press play.
    _playing = !MediaQuery.disableAnimationsOf(context);
    _open();
  }

  @override
  void didUpdateWidget(ExerciseMotion old) {
    super.didUpdateWidget(old);
    if (old.exercise.id == widget.exercise.id) return;
    _video?.dispose();
    _video = null;
    _muscles = widget.exercise.primary.toSet();
    _clock.value = 0;
    _open();
  }

  Future<void> _open() async {
    _apply();
    final asset = widget.exercise.clipAsset;
    if (asset == null) return;
    final v = VideoPlayerController.asset(asset, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    try {
      await v.initialize();
      await v.setLooping(true);
      await v.setVolume(0);
    } catch (_) {
      // The animated figure stays on screen if this device cannot play it.
      await v.dispose();
      return;
    }
    if (!mounted || widget.exercise.clipAsset != asset) {
      await v.dispose();
      return;
    }
    setState(() => _video = v);
    _apply();
  }

  void _apply() {
    final v = _video, m = _move, go = _playing && _shown;
    if (v != null) {
      v.setPlaybackSpeed(_slow ? .5 : 1);
      go && _film ? v.play() : v.pause();
    }
    if (m == null || _film) return _clock.stop();
    _clock.duration = Duration(milliseconds: (m.seconds * (_slow ? 2000 : 1000)).round());
    go ? _clock.repeat() : _clock.stop();
  }

  void _set(VoidCallback change) {
    setState(change);
    _apply();
  }

  @override
  void dispose() {
    _video?.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _video, e = widget.exercise, c = context.c, m = _move;
    final top = MediaQuery.paddingOf(context).top + Gap.s;
    return SystemBars(light: c.dark || _film || (m == null && e.photo != null), child: Semantics(
      label: '${_film ? 'Video' : 'Animation'} showing ${e.name}',
      container: true,
      child: RepaintBoundary(
        child: ClipRect(
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: coachBackdrop(c)),
            if (v != null && _film) ...[
              FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: v.value.size.width, height: v.value.size.height, child: VideoPlayer(v))),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x80000000), Color(0x00000000)], stops: [0, .35]))),
              if (widget.fade != null)
                DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [widget.fade!.withValues(alpha: 0), widget.fade!], stops: const [.72, 1]))),
            ] else if (m != null)
              CustomPaint(painter: CoachPainter(m, _clock, _muscles, coachColors(c), inset: EdgeInsets.fromLTRB(20, top + 54, 20, 56))),
            if (m == null && !_film && e.photo != null) Image.asset(e.photo!, fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, __, ___) => const SizedBox()),
            Positioned(
              left: Gap.m, right: Gap.m, top: top,
              child: Row(children: [
                ?widget.leading,
                const Spacer(),
                if (v != null && m != null)
                  Padding(padding: const EdgeInsets.only(right: Gap.s), child: StageButton(_film ? 'Show muscles' : 'Show video', icon: _film ? Icons.accessibility_new_rounded : Icons.videocam_rounded, onTap: () => _set(() => _figure = !_figure))),
                StageButton(_slow ? 'Full speed' : 'Half speed', text: _slow ? '1x' : '0.5x', onTap: () => _set(() => _slow = !_slow)),
                const SizedBox(width: Gap.s),
                StageButton(_playing ? 'Pause' : 'Play', icon: _playing ? Icons.pause_rounded : Icons.play_arrow_rounded, onTap: () => _set(() => _playing = !_playing)),
                for (final t in widget.trailing) ...[const SizedBox(width: Gap.s), t],
              ]),
            ),
            if (m != null && !_film)
              Positioned(
                left: Gap.page, right: Gap.page, bottom: 14,
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _clock,
                    builder: (context, _) {
                      final cue = m.at(_clock.value * m.seconds).$2;
                      return cue.isEmpty ? const SizedBox() : Text(cue, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: context.t.titleSmall?.copyWith(color: c.web ? c.plate.on : c.ink));
                    },
                  ),
                ),
              ),
          ]),
        ),
      ),
    ));
  }
}

/// A round or pill button that stays readable on top of film.
class StageButton extends StatelessWidget {
  const StageButton(this.label, {this.icon, this.text, required this.onTap, super.key});
  final String label;
  final IconData? icon;
  final String? text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: Material(
            color: const Color(0xB0130D1C),
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: text == null ? 0 : 14),
                  child: Center(
                    widthFactor: 1, heightFactor: 1,
                    child: text == null ? Icon(icon, color: Colors.white, size: 25) : Text(text!, textScaler: TextScaler.noScaling, style: context.t.labelMedium?.copyWith(color: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb(this.exercise, {this.size = 64, this.wide = 1.2, super.key});
  final Exercise? exercise;
  final double size, wide;

  @override
  Widget build(BuildContext context) {
    final e = exercise, c = context.c, photo = e?.photo;
    final move = moveFor(e?.move);
    // The end of the first beat is the most telling moment of a movement.
    Widget figure() => ColoredBox(
          color: coachBackdrop(c),
          child: move == null
              ? Icon(Icons.fitness_center_rounded, color: c.muted)
              : CustomPaint(size: Size.infinite, painter: CoachPainter(move, AlwaysStoppedAnimation((move.beats.first.$2 * .98 / move.seconds).clamp(0, .99)), e!.primary.toSet(), coachColors(c), inset: const EdgeInsets.all(7))),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.thumb),
      child: SizedBox(
        width: size * wide, height: size,
        child: photo == null ? ClipRect(child: figure()) : Image.asset(photo, fit: BoxFit.cover, cacheWidth: 300, excludeFromSemantics: true, gaplessPlayback: true, errorBuilder: (_, __, ___) => figure()),
      ),
    );
  }
}
