import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/exercises/domain/exercise_technique_animation.dart';
import 'package:fitforge_ai/features/exercises/presentation/exercise_animation_player.dart';

void main() {
  group('ExerciseTechniqueAnimation.tryParse', () {
    test('accepts a complete, reviewed, redistribution-cleared animation', () {
      final parsed = ExerciseTechniqueAnimation.tryParse(_animation());

      expect(parsed, isNotNull);
      expect(parsed!.frames, hasLength(3));
      expect(
        parsed.frames.first.joints.keys,
        containsAll(ExerciseTechniqueAnimation.requiredJoints),
      );
      expect(parsed.review.qualifications, 'Certified strength coach');
      expect(parsed.license, 'CC BY-SA 4.0');
    });

    test('rejects draft or missing review records', () {
      expect(
        ExerciseTechniqueAnimation.tryParse(_animation(status: 'draft')),
        isNull,
      );
      expect(
        ExerciseTechniqueAnimation.tryParse(_animation()..remove('review')),
        isNull,
      );
    });

    test('rejects incomplete poses and out-of-range coordinates', () {
      final missingJoint = _animation();
      ((missingJoint['frames'] as List).first as Map)['joints'].remove(
        'leftKnee',
      );
      expect(ExerciseTechniqueAnimation.tryParse(missingJoint), isNull);

      final outsideCanvas = _animation();
      ((((outsideCanvas['frames'] as List).first as Map)['joints'])
          as Map)['head'] = [
        1.1,
        0.1,
      ];
      expect(ExerciseTechniqueAnimation.tryParse(outsideCanvas), isNull);
    });

    test(
      'rejects unapproved animation licenses and non-HTTPS review references',
      () {
        final invalidLicense = _animation();
        invalidLicense['license'] = 'All rights reserved';
        expect(ExerciseTechniqueAnimation.tryParse(invalidLicense), isNull);

        final insecureReference = _animation();
        ((insecureReference['review'] as Map))['referenceUrl'] =
            'http://example.org/form';
        expect(ExerciseTechniqueAnimation.tryParse(insecureReference), isNull);
      },
    );

    testWidgets(
      'shows reviewed phase cues, source controls, and reduced-motion play state',
      (tester) async {
        final animation = ExerciseTechniqueAnimation.tryParse(_animation())!;
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: ExerciseAnimationPlayer(animation: animation),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Reviewed side-view technique'), findsOneWidget);
        expect(find.text('Start'), findsOneWidget);
        expect(find.text('Brace and keep a neutral spine.'), findsOneWidget);
        expect(
          find.byTooltip('Animation disabled by reduced-motion setting'),
          findsOneWidget,
        );
        final playbackButton = tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('Animation disabled by reduced-motion setting'),
            matching: find.byType(IconButton),
          ),
        );
        expect(playbackButton.onPressed, isNull);
        expect(
          find.text(
            'Animation credit: Original vector pose sequence · CC BY-SA 4.0',
          ),
          findsOneWidget,
        );
      },
    );
  });
}

Map<String, dynamic> _animation({String status = 'approved'}) => {
  'schemaVersion': 1,
  'status': status,
  'view': 'side',
  'cycleSeconds': 3.5,
  'frames': [
    _frame('Start', 'Brace and keep a neutral spine.'),
    _frame('Lower', 'Move with control through a comfortable range.'),
    _frame('Return', 'Drive smoothly without losing posture.'),
  ],
  'review': {
    'reviewerId': 'reviewer-1',
    'qualifications': 'Certified strength coach',
    'reviewedAt': '2025-01-15T10:00:00Z',
    'referenceUrl': 'https://example.org/technique-review',
  },
  'attribution': 'Original vector pose sequence',
  'license': 'CC BY-SA 4.0',
};

Map<String, dynamic> _frame(String label, String cue) => {
  'label': label,
  'cue': cue,
  'joints': {
    for (final joint in ExerciseTechniqueAnimation.requiredJoints)
      joint: switch (joint) {
        'head' => [0.5, 0.12],
        'neck' => [0.5, 0.23],
        'leftShoulder' => [0.43, 0.26],
        'rightShoulder' => [0.57, 0.26],
        'leftElbow' => [0.37, 0.36],
        'rightElbow' => [0.63, 0.36],
        'leftWrist' => [0.35, 0.46],
        'rightWrist' => [0.65, 0.46],
        'leftHip' => [0.46, 0.52],
        'rightHip' => [0.54, 0.52],
        'leftKnee' => [0.45, 0.72],
        'rightKnee' => [0.55, 0.72],
        'leftAnkle' => [0.44, 0.9],
        'rightAnkle' => [0.56, 0.9],
        'leftToe' => [0.38, 0.92],
        'rightToe' => [0.62, 0.92],
        _ => [0.5, 0.5],
      },
  },
};
