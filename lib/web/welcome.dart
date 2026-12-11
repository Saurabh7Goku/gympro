import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/session.dart';
import '../features/auth/auth_screens.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';
import 'parts.dart';

/// The first page of the app on a computer: sign in on the left, and four
/// lifters training on their plates on the right.
class WebWelcome extends ConsumerWidget {
  const WebWelcome({super.key});

  static const _lifts = [
    (Plate.red, 'deadlift', {'glutes', 'hamstrings'}), (Plate.yellow, 'cleanpress', {'shoulders', 'quadriceps'}),
    (Plate.blue, 'squat:back', {'quadriceps', 'glutes'}), (Plate.green, 'swing', {'glutes', 'hamstrings'}),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cloud = ref.watch(cloudReadyProvider), session = ref.read(sessionProvider.notifier);
    const ink = Color(0xFF0E1230), soft = Color(0xFFC6CCE6);
    Widget demo(String label, Role role, {bool main = false}) => FilledButton(
          style: FilledButton.styleFrom(backgroundColor: main ? Plate.yellow.color : Colors.white, foregroundColor: ink),
          onPressed: () => session.openDemo(role),
          child: Text(label, textAlign: TextAlign.center),
        );
    return Scaffold(
      backgroundColor: ink,
      body: Row(children: [
        Expanded(
          flex: 11,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 40),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 80),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [const PlateMark(size: 40), const SizedBox(width: 12), Text('GymPro', textScaler: TextScaler.noScaling, style: wide(28, color: Colors.white, width: 112))]),
                      const SizedBox(height: 44),
                      Semantics(header: true, child: Text('Run the gym. Train in it too.', style: wide(50, color: Colors.white, height: 1.04))),
                      const SizedBox(height: 20),
                      Text('Owners look after members, fees and attendance. Members get guided workouts, food tracking and their progress.', style: context.t.bodyLarge?.copyWith(color: soft)),
                      const SizedBox(height: 36),
                      if (cloud) ...[
                        FilledButton(style: FilledButton.styleFrom(backgroundColor: Plate.yellow.color, foregroundColor: ink), onPressed: () => push(context, const AccountScreen(create: true)), child: const Text('Create account')),
                        const SizedBox(height: 14),
                        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: ink), onPressed: () => push(context, const AccountScreen(create: false)), child: const Text('Sign in')),
                        const SizedBox(height: 36),
                      ],
                      Text('Look around a sample gym, no account needed', style: context.t.titleSmall?.copyWith(color: Colors.white)),
                      const SizedBox(height: 12),
                      Row(children: [Expanded(child: demo('Open as owner', Role.owner, main: !cloud)), const SizedBox(width: 14), Expanded(child: demo('Open as member', Role.member))]),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 12,
          child: ExcludeSemantics(
            child: Column(children: [
              for (var r = 0; r < 2; r++)
                Expanded(
                  child: Row(children: [
                    for (final (plate, move, muscles) in _lifts.skip(r * 2).take(2))
                      Expanded(
                        child: ColoredBox(
                          color: plate.color,
                          child: Stack(children: [
                            Positioned(left: 0, right: 0, bottom: 0, height: 64, child: ColoredBox(color: plate.deep)),
                            Positioned.fill(bottom: 34, top: 30, child: Lifter(move, muscles, plate: plate)),
                          ]),
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
