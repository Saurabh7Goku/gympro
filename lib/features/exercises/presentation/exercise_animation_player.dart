import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/exercise_technique_animation.dart';

class ExerciseAnimationPlayer extends StatefulWidget {
  const ExerciseAnimationPlayer({super.key, required this.animation});
  final ExerciseTechniqueAnimation animation;

  @override
  State<ExerciseAnimationPlayer> createState() =>
      _ExerciseAnimationPlayerState();
}

class _ExerciseAnimationPlayerState extends State<ExerciseAnimationPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _playing = true;
  bool _userPaused = false;
  bool _motionReduced = false;
  double _speed = 1;

  Duration get _period => Duration(
    milliseconds: (widget.animation.cycleSeconds * 1000 / _speed).round(),
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _period)..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motionReduced = MediaQuery.of(context).disableAnimations;
    if (motionReduced == _motionReduced) return;
    _motionReduced = motionReduced;
    if (_motionReduced) {
      _playing = false;
      _controller.stop();
    } else if (!_userPaused) {
      _playing = true;
      _controller.repeat(period: _period);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_motionReduced) return;
    setState(() {
      _userPaused = !_userPaused;
      _playing = !_userPaused;
    });
    if (_playing) {
      _controller.repeat(period: _period);
    } else {
      _controller.stop();
    }
  }

  void _changeSpeed(double value) {
    setState(() => _speed = value);
    if (_playing) _controller.repeat(period: _period);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final framePosition = _controller.value * widget.animation.frames.length;
      final frameIndex = framePosition.floor().clamp(
        0,
        widget.animation.frames.length - 1,
      );
      final nextIndex = (frameIndex + 1) % widget.animation.frames.length;
      final fraction = framePosition - frameIndex;
      final current = widget.animation.frames[frameIndex];
      final next = widget.animation.frames[nextIndex];
      final joints = <String, TechniquePoint>{
        for (final joint in ExerciseTechniqueAnimation.requiredJoints)
          joint: _lerpPoint(
            current.joints[joint]!,
            next.joints[joint]!,
            fraction,
          ),
      };
      final equipment = [
        for (var index = 0; index < current.equipment.length; index++)
          TechniqueStroke(
            type: current.equipment[index].type,
            start: _lerpPoint(
              current.equipment[index].start,
              next.equipment[index].start,
              fraction,
            ),
            end: _lerpPoint(
              current.equipment[index].end,
              next.equipment[index].end,
              fraction,
            ),
          ),
      ];
      final phase = fraction < 0.5 ? current : next;
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reviewed ${widget.animation.view}-view technique',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  PopupMenuButton<double>(
                    tooltip: 'Animation speed',
                    initialValue: _speed,
                    onSelected: _changeSpeed,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 0.5, child: Text('Half speed')),
                      PopupMenuItem(value: 1, child: Text('Normal speed')),
                      PopupMenuItem(value: 1.5, child: Text('1.5× speed')),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('${_speed}×'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Semantics(
                image: true,
                label: '${phase.label}. ${phase.cue}',
                child: AspectRatio(
                  aspectRatio: 1.35,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: CustomPaint(
                      painter: _TechniquePainter(
                        joints: joints,
                        equipment: equipment,
                        view: widget.animation.view,
                        colors: Theme.of(context).colorScheme,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(phase.label, style: Theme.of(context).textTheme.titleSmall),
              Text(phase.cue, style: Theme.of(context).textTheme.bodyMedium),
              Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: _motionReduced
                        ? 'Animation disabled by reduced-motion setting'
                        : _playing
                        ? 'Pause animation'
                        : 'Play animation',
                    onPressed: _motionReduced ? null : _toggle,
                    icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                  ),
                  Expanded(
                    child: Slider(
                      value: _controller.value,
                      onChanged: (value) {
                        if (_playing) setState(() => _playing = false);
                        _controller.stop();
                        _controller.value = value;
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Replay animation',
                    onPressed: () {
                      _controller.value = 0;
                      if (_playing) _controller.repeat(period: _period);
                    },
                    icon: const Icon(Icons.replay),
                  ),
                ],
              ),
              Text(
                'Reviewed by ${widget.animation.review.qualifications} (${widget.animation.review.reviewerId}) · ${_date(widget.animation.review.reviewedAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Animation credit: ${widget.animation.attribution} · ${widget.animation.license}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async => launchUrl(
                    Uri.parse(widget.animation.review.referenceUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Open reviewed technique reference'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  TechniquePoint _lerpPoint(TechniquePoint a, TechniquePoint b, double t) =>
      TechniquePoint(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _TechniquePainter extends CustomPainter {
  const _TechniquePainter({
    required this.joints,
    required this.equipment,
    required this.view,
    required this.colors,
  });
  final Map<String, TechniquePoint> joints;
  final List<TechniqueStroke> equipment;
  final String view;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final near = Paint()
      ..color = colors.primary
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final far = Paint()
      ..color = colors.onSurfaceVariant.withValues(alpha: 0.7)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final jointsPaint = Paint()
      ..color = colors.primary
      ..style = PaintingStyle.fill;
    final equipmentPaint = Paint()
      ..color = colors.tertiary
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in equipment) {
      final start = _offset(stroke.start, size);
      final end = _offset(stroke.end, size);
      canvas.drawLine(start, end, equipmentPaint);
      if (stroke.type == 'barbell' || stroke.type == 'dumbbell') {
        canvas.drawCircle(
          start,
          stroke.type == 'barbell' ? 8 : 6,
          equipmentPaint..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          end,
          stroke.type == 'barbell' ? 8 : 6,
          equipmentPaint..style = PaintingStyle.fill,
        );
        equipmentPaint.style = PaintingStyle.stroke;
      }
    }

    final head = _joint('head', size);
    final neck = _joint('neck', size);
    canvas.drawCircle(
      head,
      14,
      Paint()
        ..color = colors.secondaryContainer
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      head,
      14,
      Paint()
        ..color = colors.primary
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    _segment(canvas, neck, head + Offset(0, 12), near);

    final leftShoulder = _joint('leftShoulder', size);
    final rightShoulder = _joint('rightShoulder', size);
    final leftHip = _joint('leftHip', size);
    final rightHip = _joint('rightHip', size);
    final centerShoulder = (leftShoulder + rightShoulder) / 2;
    final centerHip = (leftHip + rightHip) / 2;
    _segment(canvas, neck, leftShoulder, far);
    _segment(canvas, neck, rightShoulder, near);
    _segment(canvas, leftShoulder, rightShoulder, near);
    _segment(canvas, centerShoulder, centerHip, near);
    _segment(canvas, leftHip, rightHip, near);

    for (final side in ['left', 'right']) {
      final paint = side == 'left' ? far : near;
      _segment(
        canvas,
        _joint('${side}Shoulder', size),
        _joint('${side}Elbow', size),
        paint,
      );
      _segment(
        canvas,
        _joint('${side}Elbow', size),
        _joint('${side}Wrist', size),
        paint,
      );
      _segment(
        canvas,
        _joint('${side}Hip', size),
        _joint('${side}Knee', size),
        paint,
      );
      _segment(
        canvas,
        _joint('${side}Knee', size),
        _joint('${side}Ankle', size),
        paint,
      );
      _segment(
        canvas,
        _joint('${side}Ankle', size),
        _joint('${side}Toe', size),
        paint,
      );
      for (final name in [
        '${side}Elbow',
        '${side}Wrist',
        '${side}Hip',
        '${side}Knee',
        '${side}Ankle',
      ]) {
        canvas.drawCircle(_joint(name, size), 4.5, jointsPaint);
      }
    }

    final floorY =
        [
          _joint('leftToe', size).dy,
          _joint('rightToe', size).dy,
          _joint('leftAnkle', size).dy,
          _joint('rightAnkle', size).dy,
        ].reduce((a, b) => a > b ? a : b) +
        5;
    canvas.drawLine(
      Offset(size.width * 0.08, floorY),
      Offset(size.width * 0.92, floorY),
      Paint()
        ..color = colors.outlineVariant
        ..strokeWidth = 2,
    );
    final label = TextPainter(
      text: TextSpan(
        text: view.toUpperCase(),
        style: TextStyle(
          color: colors.onSurfaceVariant,
          fontSize: 10,
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(size.width - label.width - 12, 10));
  }

  Offset _joint(String name, Size size) => _offset(joints[name]!, size);
  Offset _offset(TechniquePoint point, Size size) =>
      Offset(point.x * size.width, point.y * size.height);
  void _segment(Canvas canvas, Offset start, Offset end, Paint paint) =>
      canvas.drawLine(start, end, paint);

  @override
  bool shouldRepaint(covariant _TechniquePainter oldDelegate) => true;
}
