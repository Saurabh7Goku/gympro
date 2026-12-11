import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/app.dart';
import 'package:gympro/data/active_workout.dart';
import 'package:gympro/data/exercise_library.dart';
import 'package:gympro/data/providers.dart';
import 'package:gympro/data/session.dart';
import 'package:gympro/features/auth/auth_screens.dart';
import 'package:gympro/features/member/exercise_screens.dart';
import 'package:gympro/features/member/food_tab.dart';
import 'package:gympro/features/member/interval_timer.dart';
import 'package:gympro/features/member/my_gym_tab.dart';
import 'package:gympro/features/member/profile_screen.dart';
import 'package:gympro/features/member/program_editor.dart';
import 'package:gympro/features/member/train_tab.dart';
import 'package:gympro/features/member/workout_screen.dart';
import 'package:gympro/features/owner/coaching_tab.dart';
import 'package:gympro/features/owner/member_screens.dart';
import 'package:gympro/features/owner/more_tab.dart';
import 'package:gympro/features/shared/about_screen.dart';
import 'package:gympro/models/models.dart';

import 'helpers.dart';

/// Opens every screen of both sides at a small phone, a large phone with big
/// text in dark mode, and a tablet. Overflows and build errors fail the test.
/// Set SHOTS to a folder to also save pictures.
final _shots = Platform.environment['SHOTS'];

Future<void> _save(WidgetTester tester, GlobalKey key, String name) async {
  if (_shots == null) return;
  await tester.runAsync(() async {
    final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: double.parse(Platform.environment['SCALE'] ?? '1'));
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png')..createSync(recursive: true)..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  late ExerciseLibrary library;
  setUpAll(() async {
    await loadFonts();
    library = ExerciseLibrary.parse(File('assets/exercises/library.json').readAsStringSync());
  });

  final looks = {
    'phone': (const Size(360, 780), 1.0, Brightness.light),
    'dark': (const Size(390, 844), 1.0, Brightness.dark),
    'dark-large-text': (const Size(360, 800), 1.6, Brightness.dark),
    'light-large-text': (const Size(360, 800), 1.6, Brightness.light),
    'tablet': (const Size(1180, 1000), 1.0, Brightness.light),
    'tablet-dark': (const Size(1180, 820), 1.0, Brightness.dark),
  };

  for (final look in looks.entries) {
    Future<(GlobalKey, ProviderContainer)> open(WidgetTester tester, Role role) async {
      size(tester, look.value.$1, text: look.value.$2, brightness: look.value.$3);
      final c = (await tester.runAsync(() => demo(role, library)))!;
      addTearDown(c.dispose);
      final key = GlobalKey();
      await tester.pumpWidget(UncontrolledProviderScope(container: c, child: RepaintBoundary(key: key, child: const GymProApp())));
      await settle(tester);
      return (key, c);
    }

    for (final role in const [Role.member, Role.owner]) {
      testWidgets('${role.name} tabs, ${look.key}', (tester) async {
        final (key, c) = await open(tester, role);
        for (var i = 0; i < 4; i++) {
          c.read(tabProvider.notifier).go(i);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '${role.name} tab $i');
          await _save(tester, key, '${look.key}/${role.name}-$i');
          // Scroll to the end so every section is built.
          for (var n = 1; n < 6; n++) {
            await tester.dragFrom(Offset(look.value.$1.width / 2, look.value.$1.height * .55), Offset(0, -look.value.$1.height * .5));
            await settle(tester, 2);
            if (n < 4) await _save(tester, key, '${look.key}/${role.name}-$i-s$n');
          }
          expect(tester.takeException(), isNull, reason: '${role.name} tab $i, scrolled');
          await _save(tester, key, '${look.key}/${role.name}-$i-end');
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('member pages, ${look.key}', (tester) async {
      final (key, c) = await open(tester, Role.member);
      final squat = library.byId['Barbell_Squat']!;
      c.read(activeWorkoutProvider.notifier).start('Push day', items: c.read(allProgramsProvider).firstWhere((p) => p.id == 'demo-strength').days.first.items, library: library);
      final pages = <String, Widget>{
        'exercise': ExerciseScreen(squat), 'browser': const ExerciseBrowser(), 'workout': const WorkoutScreen(), 'program': ProgramScreen(c.read(allProgramsProvider).last),
        'editor': ProgramEditor(forGym: false, program: c.read(allProgramsProvider).first), 'food-add': const AddFoodScreen(meal: 'Lunch', day: '2026-01-01'),
        'gym': const MyGymScreen(), 'diet': DietScreen(c.read(dietsProvider).value!.first), 'pay': const PayScreen(), 'notices': const NoticesScreen(), 'profile': const ProfileScreen(),
        'timer': const IntervalTimerScreen(), 'credits': const CreditsScreen(),
      };
      for (final p in pages.entries) {
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(MaterialPageRoute<void>(builder: (_) => p.value));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: p.key);
        await _save(tester, key, '${look.key}/page-${p.key}');
        await tester.dragFrom(Offset(look.value.$1.width / 2, look.value.$1.height * .5), Offset(0, -look.value.$1.height * .45));
        await settle(tester, 3);
        expect(tester.takeException(), isNull, reason: '${p.key}, scrolled');
        await _save(tester, key, '${look.key}/page-${p.key}-s');
        nav.popUntil((r) => r.isFirst);
        await settle(tester, 3);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('owner pages, ${look.key}', (tester) async {
      final (key, c) = await open(tester, Role.owner);
      final pages = <String, Widget>{
        'coaching': const Scaffold(body: CoachingTab(back: true)), 'member': const MemberScreen(demoMember), 'member-late': const MemberScreen('m13'), 'poster': const PosterScreen(), 'notices': const NoticeAdmin(), 'classes': const ClassAdmin(),
        'leads': const LeadsScreen(), 'trainers': const TrainersScreen(), 'details': const GymDetails(), 'diet': DietEditor(diet: c.read(dietsProvider).value?.firstOrNull),
      };
      for (final p in pages.entries) {
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(MaterialPageRoute<void>(builder: (_) => p.value));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: p.key);
        await _save(tester, key, '${look.key}/own-${p.key}');
        nav.popUntil((r) => r.isFirst);
        await settle(tester, 3);
      }
      showRenew(tester.element(find.byType(Shell)), c.read(memberProvider('m13'))!);
      await settle(tester);
      expect(tester.takeException(), isNull);
      await _save(tester, key, '${look.key}/own-renew');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('account screens, ${look.key}', (tester) async {
      final (_, c) = await open(tester, Role.member);
      await tester.runAsync(() => c.read(sessionProvider.notifier).leaveDemo());
      await settle(tester);
      expect(find.text('Open as owner'), findsOneWidget);
      for (final w in const [AccountScreen(create: true), ChooseGymScreen(), WaitingScreen()]) {
        tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => w));
        await settle(tester, 4);
        expect(tester.takeException(), isNull, reason: '$w');
      }
    });
  }
}
