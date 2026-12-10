enum ReadinessStatus { ready, restricted, incomplete }

class ReadinessPolicy {
  static ReadinessStatus evaluate({
    required bool acknowledged,
    required bool redFlagAnswer,
  }) {
    if (!acknowledged) return ReadinessStatus.incomplete;
    return redFlagAnswer ? ReadinessStatus.restricted : ReadinessStatus.ready;
  }

  static const guidance =
      'This readiness check is not medical clearance. A flagged response means FitForge will not create prescriptive exercise plans. Please speak with a qualified healthcare professional. Logging and general educational content remain available.';
}
