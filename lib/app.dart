import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fitforge_ai/l10n/app_localizations.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/presentation/profile_providers.dart';

class FitForgeRoot extends ConsumerStatefulWidget {
  const FitForgeRoot({super.key});
  @override
  ConsumerState<FitForgeRoot> createState() => _FitForgeRootState();
}

class _FitForgeRootState extends ConsumerState<FitForgeRoot> {
  static const _healthPermissionsChannel = MethodChannel(
    'fitforge/health_permissions',
  );
  StreamSubscription<RemoteMessage>? _pushOpenSubscription;

  @override
  void initState() {
    super.initState();
    _healthPermissionsChannel.setMethodCallHandler((call) async {
      if (call.method == 'showPrivacy' && mounted) {
        ref.read(appRouterProvider).go('/privacy');
      }
    });
    _pushOpenSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      if (message.data['type'] == 'weekly_review' && mounted)
        ref.read(appRouterProvider).go('/insights');
    });
    Future<void>(() async {
      try {
        final message = await FirebaseMessaging.instance.getInitialMessage();
        if (message?.data['type'] == 'weekly_review' && mounted)
          ref.read(appRouterProvider).go('/insights');
      } catch (_) {
        /* Push notifications are an optional platform capability. */
      }
    });
  }

  @override
  void dispose() {
    _pushOpenSubscription?.cancel();
    _healthPermissionsChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themePreference =
        ref.watch(currentPreferencesProvider).value?['theme'] as String? ??
        'dark';
    final themeMode = switch (themePreference) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context)?.appName ?? 'FitForge AI',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
