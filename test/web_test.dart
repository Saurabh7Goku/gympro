import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gympro/app.dart';
import 'package:gympro/data/exercise_library.dart';
import 'package:gympro/data/session.dart';
import 'package:gympro/features/owner/member_screens.dart';
import 'package:gympro/models/models.dart';
import 'package:gympro/theme/app_theme.dart';
import 'package:gympro/web/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Opens every section of the website at computer and tablet sizes. Overflows
/// and build errors fail the test. Set SHOTS to a folder to save pictures.
final _shots = Platform.environment['SHOTS'];

class _SignedOut extends SessionController {
  @override
  Session build() => const Session(stage: Stage.welcome);
}

void main() {
  late ExerciseLibrary library;
  setUpAll(() async {
    onWeb = true;
    await loadFonts();
    library = ExerciseLibrary.parse(File('assets/exercises/library.json').readAsStringSync());
  });
  tearDownAll(() => onWeb = false);

  Future<void> save(WidgetTester tester, GlobalKey key, String name) async {
    if (_shots == null) return;
    await tester.runAsync(() async {
      final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png')..createSync(recursive: true)..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  const looks = {
    'day': (Size(1440, 900), 1.0, Brightness.light),
    'night': (Size(1440, 900), 1.0, Brightness.dark),
    'tablet': (Size(834, 1100), 1.0, Brightness.light),
    'large-text': (Size(1200, 900), 1.6, Brightness.light),
    'narrow': (Size(390, 844), 1.0, Brightness.light),
  };
  for (final look in looks.entries) {
    for (final role in const [Role.owner, Role.member]) {
      testWidgets('${role.name}, ${look.key}', (tester) async {
        size(tester, look.value.$1, text: look.value.$2, brightness: look.value.$3);
        final c = (await tester.runAsync(() => demo(role, library)))!;
        addTearDown(c.dispose);
        final key = GlobalKey();
        await tester.pumpWidget(UncontrolledProviderScope(container: c, child: RepaintBoundary(key: key, child: const GymProApp())));
        await settle(tester);
        for (var i = 0; i < (role == Role.owner && look.key != 'narrow' ? 5 : 4); i++) {
          c.read(tabProvider.notifier).go(i);
          await settle(tester, 8);
          await save(tester, key, '${look.key}/${role.name}-$i');
          final list = find.byType(Scrollable).hitTestable().evaluate().map((e) => (e as StatefulElement).state as ScrollableState).where((s) => s.position.axis == Axis.vertical && s.position.maxScrollExtent > 0).lastOrNull;
          list?.position.jumpTo((list.position.maxScrollExtent).clamp(0, look.value.$1.height - 120));
          await settle(tester, 3);
          await save(tester, key, '${look.key}/${role.name}-$i-b');
          list?.position.jumpTo(0);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('Ctrl K finds a member and opens their page beside the list', (tester) async {
    size(tester, const Size(1440, 900));
    final c = (await tester.runAsync(() => demo(Role.owner, library)))!;
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const GymProApp()));
    await settle(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(tester);
    expect(find.text('Find anything'), findsWidgets);
    await tester.enterText(find.byType(TextField).last, 'priya');
    await settle(tester, 2);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    final page = tester.getRect(find.byType(MemberScreen));
    expect(page.width, lessThan(800));
    expect(page.right, 1440);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.byType(MemberScreen), findsNothing);
  });

  testWidgets('the sign-in page fits a computer screen', (tester) async {
    for (final s in const [Size(1440, 900), Size(920, 640)]) {
      size(tester, s);
      SharedPreferences.setMockInitialValues({});
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
      for (final cloud in const [true, false]) {
        await tester.pumpWidget(ProviderScope(key: UniqueKey(), overrides: [prefsProvider.overrideWithValue(prefs), cloudReadyProvider.overrideWithValue(cloud), sessionProvider.overrideWith(_SignedOut.new)], child: Theme(data: buildTheme(Brightness.light), child: const MaterialApp(home: WebWelcome()))));
        await tester.pump();
        expect(find.text('Open as owner'), findsOneWidget);
        expect(find.text('Sign in'), cloud ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
