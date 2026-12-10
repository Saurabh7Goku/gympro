import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/exercises/presentation/exercise_technique_section.dart';

void main() {
  testWidgets('unreviewed exercise shows the safe technique fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExerciseTechniqueSection(exercise: {})),
      ),
    );

    expect(find.text('Reviewed animation unavailable'), findsOneWidget);
    expect(
      find.textContaining('does not have an approved movement animation yet'),
      findsOneWidget,
    );
  });
}
