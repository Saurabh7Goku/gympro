import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fitforge_ai/core/theme/app_theme.dart';
import 'package:fitforge_ai/core/widgets/premium_layout.dart';

import '../fixtures/training_profile.dart';

import 'package:fitforge_ai/core/units/fitness_calculations.dart';
import 'package:fitforge_ai/features/auth/data/auth_repository.dart';
import 'package:fitforge_ai/features/auth/presentation/auth_providers.dart';
import 'package:fitforge_ai/features/auth/presentation/sign_in_screen.dart';
import 'package:fitforge_ai/features/auth/presentation/sign_up_screen.dart';
import 'package:fitforge_ai/features/auth/presentation/password_reset_screen.dart';
import 'package:fitforge_ai/features/auth/presentation/verify_email_screen.dart';
import 'package:fitforge_ai/features/home/presentation/app_shell.dart';
import 'package:fitforge_ai/features/home/presentation/landing_screen.dart';
import 'package:fitforge_ai/features/home/presentation/home_screen.dart';
import 'package:fitforge_ai/features/home/presentation/plan_screen.dart';
import 'package:fitforge_ai/features/home/presentation/train_screen.dart';
import 'package:fitforge_ai/features/home/presentation/progress_screen.dart';
import 'package:fitforge_ai/features/home/presentation/settings_screen.dart';
import 'package:fitforge_ai/features/home/presentation/privacy_screen.dart';
import 'package:fitforge_ai/features/profile/domain/user_profile.dart';
import 'package:fitforge_ai/features/profile/data/profile_repository.dart';
import 'package:fitforge_ai/features/profile/presentation/profile_providers.dart';
import 'package:fitforge_ai/features/plans/presentation/plan_providers.dart';
import 'package:fitforge_ai/features/plans/data/exercise_catalogue_repository.dart';
import 'package:fitforge_ai/features/workouts/presentation/workout_providers.dart';
import 'package:fitforge_ai/features/workouts/data/workout_repository.dart';
import 'package:fitforge_ai/features/workouts/presentation/routine_screen.dart';
import 'package:fitforge_ai/features/body/presentation/body_metrics_screen.dart';
import 'package:fitforge_ai/features/body/presentation/body_providers.dart';
import 'package:fitforge_ai/features/cardio/presentation/cardio_screen.dart';
import 'package:fitforge_ai/features/cardio/presentation/cardio_providers.dart';
import 'package:fitforge_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:fitforge_ai/features/nutrition/presentation/nutrition_screen.dart';
import 'package:fitforge_ai/features/nutrition/presentation/nutrition_providers.dart';
import 'package:fitforge_ai/features/coach/presentation/coach_screen.dart';
import 'package:fitforge_ai/features/coach/presentation/coach_providers.dart';
import 'package:fitforge_ai/features/habits/presentation/habits_screen.dart';
import 'package:fitforge_ai/features/habits/presentation/habit_providers.dart';
import 'package:fitforge_ai/features/insights/presentation/insights_screen.dart';
import 'package:fitforge_ai/features/insights/presentation/insights_providers.dart';
import 'package:fitforge_ai/features/health/presentation/health_screen.dart';
import 'package:fitforge_ai/features/onboarding/presentation/onboarding_screen.dart';
import 'package:fitforge_ai/features/exercises/presentation/exercise_browser_screen.dart';

class _User extends Fake implements User {
  @override
  String get uid => 'design-test';
  @override
  String? get email => 'athlete@example.com';
}

class _Auth extends Fake implements AuthRepository {
  @override
  User? get currentUser => null;
}

class _Profiles extends Fake implements ProfileRepository {
  @override
  Future<void> saveDraft(String uid, Map<String, dynamic> draft) async {}
}

class _Catalogue extends Fake implements ExerciseCatalogueRepository {
  @override
  Future<List<Map<String, dynamic>>> browse({
    required String uid,
    String search = '',
    String? muscle,
    String? equipment,
    String? difficulty,
  }) async => [];
  @override
  Future<Set<String>> favorites(String uid) async => {};
}

final screens = <String, Widget>{
  '/welcome': const LandingScreen(),
  '/sign-in': const SignInScreen(),
  '/sign-up': const SignUpScreen(),
  '/reset-password': const PasswordResetScreen(),
  '/verify-email': const VerifyEmailScreen(),
  '/onboarding': const OnboardingScreen(),
  '/privacy': const PrivacyScreen(),
  '/home': const HomeScreen(),
  '/plan': const PlanScreen(),
  '/train': const TrainScreen(),
  '/progress': const ProgressScreen(),
  '/settings': const SettingsScreen(),
  '/nutrition': const NutritionScreen(),
  '/cardio': const CardioScreen(),
  '/body': const BodyMetricsScreen(),
  '/coach': const CoachScreen(),
  '/habits': const HabitsScreen(),
  '/insights': const InsightsScreen(),
  '/health': const HealthScreen(),
  '/exercises': const ExerciseBrowserScreen(),
  '/routines': const RoutineScreen(),
};
const public = [
  '/welcome',
  '/sign-in',
  '/sign-up',
  '/reset-password',
  '/verify-email',
  '/onboarding',
  '/privacy',
];

Future<void> render(
  WidgetTester tester,
  String path,
  Size size, {
  bool dark = false,
  double scale = 1,
  bool populated = false,
  UserProfile trainingProfile = profile,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  final router = GoRouter(
    initialLocation: path,
    routes: [
      for (final entry in screens.entries)
        GoRoute(
          path: entry.key,
          builder: (_, state) => public.contains(entry.key)
              ? entry.value
              : AppShell(child: entry.value),
        ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_Auth()),
      profileRepositoryProvider.overrideWithValue(_Profiles()),
      authStateProvider.overrideWithValue(AsyncData(_User())),
      currentProfileProvider.overrideWithValue(AsyncData(trainingProfile)),
      currentConsentsProvider.overrideWith((ref) => Stream.value({})),
      currentPreferencesProvider.overrideWith((ref) => Stream.value({})),
      recentWorkoutsProvider.overrideWith(
        (ref) => Stream.value(
          populated
              ? [
                  WorkoutEntry(
                    id: 'test-workout',
                    startedAt: DateTime.now(),
                    payload: {
                      'mode': 'freestyle',
                      'sets': [
                        {
                          'exerciseName': 'Squat',
                          'loadKg': 60,
                          'reps': 8,
                          'setType': 'working',
                        },
                      ],
                    },
                    hasPendingWrites: false,
                  ),
                ]
              : [],
        ),
      ),
      activeWorkoutProvider.overrideWith(
        (ref) => Stream.value(
          populated
              ? WorkoutEntry(
                  id: 'test-session',
                  startedAt: DateTime.now().subtract(
                    const Duration(minutes: 5),
                  ),
                  payload: {'sets': [], 'mode': 'freestyle'},
                  hasPendingWrites: false,
                )
              : null,
        ),
      ),
      currentPlansProvider.overrideWith((ref) => Stream.value([])),
      recentCardioEntriesProvider.overrideWith((ref) => Stream.value([])),
      bodyMetricsProvider.overrideWith((ref) => Stream.value([])),
      progressPhotosProvider.overrideWith((ref) => Stream.value([])),
      nutritionDayProvider.overrideWith(
        (ref, date) => Stream.value(
          NutritionDay(localDate: date, meals: [], waterMl: 0, pending: false),
        ),
      ),
      recentNutritionDaysProvider.overrideWith((ref) => Stream.value([])),
      savedRoutinesProvider.overrideWith((ref) => Stream.value([])),
      habitGoalsProvider.overrideWith((ref, uid) => Stream.value([])),
      habitCheckInsProvider.overrideWith((ref, uid) => Stream.value([])),
      weeklyReviewsProvider.overrideWith((ref, uid) => Stream.value([])),
      coachMessagesProvider.overrideWith((ref, uid) => Stream.value([])),
      exerciseCatalogueRepositoryProvider.overrideWithValue(_Catalogue()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: const ValueKey('capture'),
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
      ),
    ),
  );
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final entry in {
      'Inter': [400, 500, 600, 700],
      'Manrope': [600, 700, 800],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final weight in entry.value) {
        loader.addFont(
          rootBundle.load('assets/fonts/${entry.key}-$weight.ttf'),
        );
      }
      await loader.load();
    }
  });
  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(800, 1000),
    const Size(1440, 1000),
  ]) {
    testWidgets('all screens fit ${size.width.toInt()} logical pixels', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final path in screens.keys) {
        await render(tester, path, size);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow or build error on $path at $size',
        );
        final contentScroll = find.descendant(
          of: find.byWidget(screens[path]!),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        );
        if (contentScroll.evaluate().isNotEmpty) {
          for (var step = 0; step < 3; step++) {
            await tester.drag(contentScroll.first, const Offset(0, -450));
            await tester.pump(const Duration(milliseconds: 100));
            expect(
              tester.takeException(),
              isNull,
              reason: 'Scrolled $path at $size',
            );
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    });
  }
  testWidgets('all screens support enlarged text and dark theme', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final path in screens.keys) {
      await render(tester, path, const Size(390, 844), dark: true, scale: 1.5);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Enlarged text layout on $path',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
  testWidgets('saved progress and active sessions fit small screens', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final path in ['/progress', '/train']) {
      await render(
        tester,
        path,
        const Size(320, 740),
        populated: true,
        scale: 1.5,
      );
      expect(tester.takeException(), isNull, reason: 'Saved records on $path');
      final scroll = find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last;
      for (var i = 0; i < 7; i++) {
        await tester.drag(scroll, const Offset(0, -420));
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.takeException(),
          isNull,
          reason: 'Scrolled saved records on $path',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
  testWidgets('sign in validates fields and toggles password visibility', (
    tester,
  ) async {
    await render(tester, '/sign-in', const Size(390, 844));
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('landing CTA opens registration', (tester) async {
    await render(tester, '/welcome', const Size(1440, 1000));
    await tester.tap(find.widgetWithText(FilledButton, 'Get started'));
    await tester.pumpAndSettle();
    expect(find.text('A stronger you starts here.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('mobile page headings keep their full width with actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppPage(
          appBar: AppBar(
            title: const Text('Your training profile'),
            actions: [
              TextButton(onPressed: () {}, child: const Text('Edit profile')),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    final title = tester.getRect(find.text('Your training profile'));
    final action = tester.getRect(find.text('Edit profile'));
    expect(title.width, greaterThan(300));
    expect(action.top, greaterThan(title.bottom));
    expect(tester.takeException(), isNull);
  });

  for (final config in [(320.0, 1.0, false), (390.0, 1.5, true)]) {
    testWidgets('all profile steps fit ${config.$1} with ${config.$2} text', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await render(
        tester,
        '/onboarding',
        Size(config.$1, 844),
        scale: config.$2,
        dark: config.$3,
        trainingProfile: profile.copyWith(formulaSex: FormulaSex.male),
      );
      for (var step = 0; step < 4; step++) {
        expect(tester.takeException(), isNull, reason: 'Profile step $step');
        final scroll = find
            .descendant(
              of: find.byType(OnboardingScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        for (var i = 0; i < 12; i++) {
          await tester.drag(scroll, const Offset(0, -400));
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Scrolled profile step $step',
          );
        }
        if (step < 3) {
          await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
          await tester.pumpAndSettle();
        }
      }
      expect(find.text('Resting energy'), findsOneWidget);
      expect(find.text('Daily energy'), findsOneWidget);
      expect(find.text('Heart-rate zones'), findsOneWidget);
      expect(find.text('Ready to review a plan'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('profile review respects coefficient, readiness and AI choices', (
    tester,
  ) async {
    await render(
      tester,
      '/onboarding',
      const Size(390, 844),
      trainingProfile: profile.copyWith(
        readinessFlag: true,
        aiProcessingConsent: false,
      ),
    );
    for (var step = 0; step < 3; step++) {
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Training plans are restricted'), findsOneWidget);
    expect(find.text('Calorie estimates skipped'), findsOneWidget);
    expect(find.text('Daily energy'), findsNothing);
    expect(find.text('Ready to review a plan'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('capture profile steps for visual review', (tester) async {
    if (!const bool.fromEnvironment('DESIGN_PREVIEWS')) return;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final dir = Directory('build/design-previews')..createSync(recursive: true);
    for (final dark in [false, true]) {
      await render(
        tester,
        '/onboarding',
        const Size(390, 844),
        dark: dark,
        trainingProfile: profile.copyWith(formulaSex: FormulaSex.male),
      );
      for (var step = 0; step < 4; step++) {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('capture')),
        );
        await tester.runAsync(() async {
          final snapshot = await boundary.toImage(pixelRatio: 2);
          final bytes = (await snapshot.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          await File(
            '${dir.path}/profile-step-$step-${dark ? 'dark' : 'light'}.png',
          ).writeAsBytes(bytes);
          snapshot.dispose();
        });
        if (step < 3) {
          await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
          await tester.pumpAndSettle();
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
  testWidgets('capture actual redesigned screens for visual review', (
    tester,
  ) async {
    if (!const bool.fromEnvironment('DESIGN_PREVIEWS')) return;
    final dir = Directory('build/design-previews')..createSync(recursive: true);
    for (final config in [
      ('/welcome', const Size(1440, 1000), false),
      ('/sign-in', const Size(1440, 1000), false),
      ('/home', const Size(1440, 1000), false),
      ('/home', const Size(390, 844), false),
      ('/home', const Size(1440, 1000), true),
      ('/sign-in', const Size(390, 844), true),
      ('/plan', const Size(390, 844), true),
      ('/nutrition', const Size(390, 844), true),
      ('/settings', const Size(390, 844), true),
      ('/onboarding', const Size(390, 844), true),
    ]) {
      await render(tester, config.$1, config.$2, dark: config.$3);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      await tester.runAsync(() async {
        final snapshot = await boundary.toImage(pixelRatio: 1);
        final bytes = (await snapshot.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List();
        await File(
          '${dir.path}/${config.$1.substring(1)}-${config.$2.width.toInt()}-${config.$3 ? 'dark' : 'light'}.png',
        ).writeAsBytes(bytes);
        snapshot.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}
