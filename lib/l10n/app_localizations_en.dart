// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FitForge AI';

  @override
  String get configurationTitle => 'Configuration needed';

  @override
  String get configurationBody =>
      'Add Firebase configuration and run the setup steps to use FitForge AI.';

  @override
  String get retry => 'Try again';

  @override
  String get continueLabel => 'Continue';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get loading => 'Loading';

  @override
  String get home => 'Home';

  @override
  String get plan => 'Plan';

  @override
  String get train => 'Train';

  @override
  String get progress => 'Progress';

  @override
  String get settings => 'Settings';

  @override
  String get emptyState => 'Your real activity will appear here as you log it.';
}
