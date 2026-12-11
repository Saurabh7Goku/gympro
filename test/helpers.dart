import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/data/demo_gym.dart';
import 'package:gympro/data/exercise_library.dart';
import 'package:gympro/data/providers.dart';
import 'package:gympro/data/session.dart';
import 'package:gympro/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A container signed in to the sample gym.
Future<ProviderContainer> demo(Role role, [ExerciseLibrary? library]) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs), if (library != null) libraryProvider.overrideWith((_) => library)]);
  await c.read(sessionProvider.notifier).openDemo(role);
  return c;
}

Future<void> loadFonts() async {
  for (final f in const {
    'Unbounded': ['Unbounded-700', 'Unbounded-800'], 'Manrope': ['Manrope-500', 'Manrope-600', 'Manrope-700', 'Manrope-800'],
    'Teko': ['Teko-600', 'Teko-700'], 'Hind': ['Hind-400', 'Hind-500', 'Hind-600', 'Hind-700'],
    'Anybody': ['Anybody'], 'AnybodyRupee': ['AnybodyRupee'], 'Hanken': ['Hanken'], 'HankenExt': ['HankenExt'],
  }.entries) {
    final l = FontLoader(f.key);
    for (final file in f.value) {
      l.addFont(Future.value(ByteData.sublistView(File('assets/type/$file.ttf').readAsBytesSync())));
    }
    await l.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  }
}

/// Lets real asset loading and the app's short timers run.
Future<void> settle(WidgetTester tester, [int rounds = 6]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void size(WidgetTester tester, Size s, {double text = 1, Brightness brightness = Brightness.light}) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
}

const demoMember = DemoGym.memberId;
