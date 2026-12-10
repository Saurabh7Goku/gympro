import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/features/profile/domain/readiness_policy.dart';

void main() {
  group('ReadinessPolicy', () {
    test('requires acknowledgement before a ready state', () {
      expect(
        ReadinessPolicy.evaluate(acknowledged: false, redFlagAnswer: false),
        ReadinessStatus.incomplete,
      );
    });

    test(
      'keeps a positive or unsure response restricted after acknowledgement',
      () {
        expect(
          ReadinessPolicy.evaluate(acknowledged: true, redFlagAnswer: true),
          ReadinessStatus.restricted,
        );
      },
    );

    test('allows the non-flagged acknowledged path', () {
      expect(
        ReadinessPolicy.evaluate(acknowledged: true, redFlagAnswer: false),
        ReadinessStatus.ready,
      );
    });
  });
}
