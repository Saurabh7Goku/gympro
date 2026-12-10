import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'session_guard.dart';
import '../../features/settings/data/account_deletion_service.dart';
import '../../features/settings/presentation/delete_account_dialog.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/auth/presentation/password_reset_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/home/presentation/app_shell.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/landing_screen.dart';
import '../../features/home/presentation/plan_screen.dart';
import '../../features/home/presentation/train_screen.dart';
import '../../features/home/presentation/progress_screen.dart';
import '../../features/home/presentation/settings_screen.dart';
import '../../features/home/presentation/privacy_screen.dart';
import '../../features/exercises/presentation/exercise_browser_screen.dart';
import '../../features/workouts/presentation/routine_screen.dart';
import '../../features/cardio/presentation/cardio_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/body/presentation/body_metrics_screen.dart';
import '../../features/coach/presentation/coach_screen.dart';
import '../../features/habits/presentation/habits_screen.dart';
import '../../features/insights/presentation/insights_screen.dart';
import '../../features/health/presentation/health_screen.dart';

final sessionGuardProvider = Provider<SessionGuard>((ref) {
  final guard = SessionGuard(FirebaseAuth.instance, FirebaseFirestore.instance);
  ref.onDispose(guard.dispose);
  return guard;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final guard = ref.watch(sessionGuardProvider);
  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: guard,
    redirect: (context, state) {
      final path = state.uri.path;
      final publicPath =
          path == '/welcome' ||
          path == '/sign-in' ||
          path == '/sign-up' ||
          path == '/reset-password' ||
          path == '/privacy';
      switch (guard.state) {
        case SessionRouteState.loading:
          return path == '/loading' ? null : '/loading';
        case SessionRouteState.signedOut:
          if (publicPath) return null;
          if (!publicPath && path != '/loading' && path != '/verify-email') {
            guard.pendingDestination = state.uri.toString();
          }
          return '/welcome';
        case SessionRouteState.onboarding:
          return path == '/onboarding' ? null : '/onboarding';
        case SessionRouteState.verifyEmail:
          return path == '/verify-email' ? null : '/verify-email';
        case SessionRouteState.ready:
          if (publicPath || path == '/loading' || path == '/verify-email') {
            return state.uri.queryParameters['continue'] ??
                guard.pendingDestination ??
                '/home';
          }
          return null;
        case SessionRouteState.deletionPending:
          return path == '/deletion-pending' ? null : '/deletion-pending';
      }
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const LandingScreen()),
      GoRoute(path: '/loading', builder: (_, __) => const _LoadingScreen()),
      GoRoute(
        path: '/sign-in',
        builder: (_, state) =>
            SignInScreen(continueTo: state.uri.queryParameters['continue']),
      ),
      GoRoute(path: '/sign-up', builder: (_, __) => const SignUpScreen()),
      GoRoute(
        path: '/reset-password',
        builder: (_, __) => const PasswordResetScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, __) => const VerifyEmailScreen(),
      ),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/deletion-pending',
        builder: (_, __) => const _DeletionPendingScreen(),
      ),
      ShellRoute(
        builder: (_, __, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/plan', builder: (_, __) => const PlanScreen()),
          GoRoute(path: '/train', builder: (_, __) => const TrainScreen()),
          GoRoute(
            path: '/progress',
            builder: (_, __) => const ProgressScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (_, __) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/exercises',
            builder: (_, __) => const ExerciseBrowserScreen(),
          ),
          GoRoute(path: '/routines', builder: (_, __) => const RoutineScreen()),
          GoRoute(path: '/cardio', builder: (_, __) => const CardioScreen()),
          GoRoute(
            path: '/nutrition',
            builder: (_, __) => const NutritionScreen(),
          ),
          GoRoute(path: '/body', builder: (_, __) => const BodyMetricsScreen()),
          GoRoute(path: '/coach', builder: (_, __) => const CoachScreen()),
          GoRoute(path: '/habits', builder: (_, __) => const HabitsScreen()),
          GoRoute(
            path: '/insights',
            builder: (_, __) => const InsightsScreen(),
          ),
          GoRoute(path: '/health', builder: (_, __) => const HealthScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();
  @override
  Widget build(context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _DeletionPendingScreen extends ConsumerWidget {
  const _DeletionPendingScreen();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ValueListenableBuilder<bool>(
          valueListenable: accountDeletionBusy,
          builder: (context, busy, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_outline, size: 42),
              const SizedBox(height: 12),
              Text(
                busy ? 'Removing your account…' : 'Account deletion',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                busy
                    ? 'Keep the app open while your records and private media are removed.'
                    : ref.read(sessionGuardProvider).clientDeletion
                    ? 'Deletion is paused. Confirm your identity to finish removing the remaining data. Some records may already have been removed.'
                    : 'Your deletion request is queued for server processing.',
              ),
              const SizedBox(height: 18),
              if (busy) const CircularProgressIndicator(),
              if (!busy && ref.read(sessionGuardProvider).clientDeletion)
                FilledButton(
                  onPressed: () => showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => DeleteAccountDialog(
                      passwordRequired:
                          FirebaseAuth.instance.currentUser?.providerData.any(
                            (provider) => provider.providerId == 'password',
                          ) ??
                          false,
                    ),
                  ),
                  child: const Text('Resume deletion'),
                ),
              FilledButton(
                onPressed: busy ? null : () => FirebaseAuth.instance.signOut(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
