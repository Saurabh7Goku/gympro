import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/dates.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import 'workout_screen.dart';
import '../../web/parts.dart';

enum _Phase { setup, ready, work, rest, done }

class IntervalTimerScreen extends StatefulWidget implements FullPage {
  const IntervalTimerScreen({super.key});
  @override
  State<IntervalTimerScreen> createState() => _IntervalTimerScreenState();
}

class _IntervalTimerScreenState extends State<IntervalTimerScreen> {
  int _work = 40, _rest = 20, _rounds = 8, _round = 1;
  _Phase _phase = _Phase.setup;
  DateTime? _until;
  int _paused = 0;
  Timer? _tick;

  bool get _running => _until != null;
  int get _left => _until == null ? _paused : (_until!.difference(DateTime.now()).inMilliseconds / 1000).ceil().clamp(0, 3600);

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    _tick?.cancel();
    _tick = null;
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
  }

  void _begin(_Phase p, int seconds) {
    _phase = p;
    _until = DateTime.now().add(Duration(seconds: seconds));
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
  }

  void _start() {
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    setState(() {
      _round = 1;
      _begin(_Phase.ready, 5);
    });
    _tick = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted || !_running) return;
      if (_left > 0) return setState(() {});
      setState(() {
        if (_phase == _Phase.work && _round >= _rounds) {
          _phase = _Phase.done;
          _until = null;
          HapticFeedback.heavyImpact();
          _stop();
        } else if (_phase == _Phase.work && _rest > 0) {
          _begin(_Phase.rest, _rest);
        } else {
          if (_phase != _Phase.ready) _round++;
          _begin(_Phase.work, _work);
        }
      });
    });
  }

  void _pause() => setState(() {
        if (_running) {
          _paused = _left;
          _until = null;
        } else {
          _until = DateTime.now().add(Duration(seconds: _paused));
        }
      });

  void _reset() {
    _stop();
    setState(() {
      _phase = _Phase.setup;
      _until = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _Phase.setup) {
      final total = _rounds * _work + (_rounds - 1) * _rest;
      return Scaffold(
        appBar: AppBar(),
        body: PageList(maxWidth: 480, children: [
          Text('Interval timer', style: context.t.headlineLarge),
          const SizedBox(height: Gap.xl),
          NumberStepper(label: 'Work', unit: 'seconds', value: _work.toDouble(), step: 5, min: 5, max: 600, onChanged: (v) => setState(() => _work = v.round())),
          NumberStepper(label: 'Rest', unit: 'seconds', value: _rest.toDouble(), step: 5, max: 600, onChanged: (v) => setState(() => _rest = v.round())),
          NumberStepper(label: 'Rounds', value: _rounds.toDouble(), step: 1, min: 1, max: 60, onChanged: (v) => setState(() => _rounds = v.round())),
          Text('Total time ${clock(total)}', style: context.t.titleMedium),
          const SizedBox(height: Gap.l),
          FilledButton(onPressed: _start, child: const Text('Start timer')),
        ]),
      );
    }
    final c = context.c;
    final (color, ink, label) = switch (_phase) {
      _Phase.work => (c.hero, c.onHero, 'Work'),
      _Phase.rest => (c.dark ? c.surface : c.nav, Colors.white, 'Rest'),
      _Phase.ready => (c.yellow, const Color(0xFF1D1140), 'Get ready'),
      _ => (c.hero, c.onHero, 'Finished'),
    };
    final button = OutlinedButton.styleFrom(foregroundColor: ink, backgroundColor: ink.withValues(alpha: .14), side: BorderSide.none, minimumSize: const Size(140, 60));
    return SystemBars(light: ThemeData.estimateBrightnessForColor(color) == Brightness.dark, solid: true, child: Scaffold(
      backgroundColor: color,
      appBar: AppBar(backgroundColor: color, foregroundColor: ink),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.page),
            child: Column(children: [
              Semantics(liveRegion: true, child: Text(label, style: context.t.displayMedium?.copyWith(color: ink))),
              if (_phase != _Phase.done)
                FittedBox(child: Text(clock(_left), style: context.display(150, color: ink).copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
              Text(_phase == _Phase.done ? '$_rounds rounds complete' : 'Round $_round of $_rounds', style: context.t.titleLarge?.copyWith(color: ink)),
              const SizedBox(height: Gap.xxl),
              Wrap(spacing: Gap.m, runSpacing: Gap.m, alignment: WrapAlignment.center, children: [
                if (_phase != _Phase.done) OutlinedButton(style: button, onPressed: _pause, child: Text(_running ? 'Pause' : 'Resume')),
                OutlinedButton(style: button, onPressed: _reset, child: Text(_phase == _Phase.done ? 'Set up again' : 'Stop')),
              ]),
            ]),
          ),
        ),
      ),
    ));
  }
}
