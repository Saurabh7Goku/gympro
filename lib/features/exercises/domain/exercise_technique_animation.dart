class TechniquePoint {
  const TechniquePoint(this.x, this.y);
  final double x;
  final double y;
}

class TechniqueStroke {
  const TechniqueStroke({
    required this.type,
    required this.start,
    required this.end,
  });
  final String type;
  final TechniquePoint start;
  final TechniquePoint end;
}

class TechniqueFrame {
  const TechniqueFrame({
    required this.label,
    required this.cue,
    required this.joints,
    required this.equipment,
  });
  final String label;
  final String cue;
  final Map<String, TechniquePoint> joints;
  final List<TechniqueStroke> equipment;
}

class TechniqueAnimationReview {
  const TechniqueAnimationReview({
    required this.reviewerId,
    required this.qualifications,
    required this.reviewedAt,
    required this.referenceUrl,
  });
  final String reviewerId;
  final String qualifications;
  final DateTime reviewedAt;
  final String referenceUrl;
}

/// A compact, human-reviewed pose cycle. Coordinates use a normalized 0–1
/// canvas and describe the movement at distinct technique checkpoints.
class ExerciseTechniqueAnimation {
  const ExerciseTechniqueAnimation({
    required this.view,
    required this.cycleSeconds,
    required this.frames,
    required this.review,
    required this.attribution,
    required this.license,
  });

  static const requiredJoints = <String>[
    'head',
    'neck',
    'leftShoulder',
    'rightShoulder',
    'leftElbow',
    'rightElbow',
    'leftWrist',
    'rightWrist',
    'leftHip',
    'rightHip',
    'leftKnee',
    'rightKnee',
    'leftAnkle',
    'rightAnkle',
    'leftToe',
    'rightToe',
  ];

  final String view;
  final double cycleSeconds;
  final List<TechniqueFrame> frames;
  final TechniqueAnimationReview review;
  final String attribution;
  final String license;

  static ExerciseTechniqueAnimation? tryParse(Object? value) {
    try {
      if (value is! Map ||
          value['schemaVersion'] != 1 ||
          value['status'] != 'approved')
        return null;
      final view = value['view'];
      final cycleSeconds = (value['cycleSeconds'] as num?)?.toDouble();
      final rawFrames = value['frames'];
      final rawReview = value['review'];
      if ((view != 'side' && view != 'front') ||
          cycleSeconds == null ||
          !cycleSeconds.isFinite ||
          cycleSeconds < 1 ||
          cycleSeconds > 12 ||
          rawFrames is! List ||
          rawFrames.length < 3 ||
          rawFrames.length > 8 ||
          rawReview is! Map)
        return null;

      final reviewedAtText = rawReview['reviewedAt'] as String? ?? '';
      final reviewedAt = DateTime.tryParse(reviewedAtText);
      final referenceUrl = rawReview['referenceUrl'] as String? ?? '';
      final referenceUri = Uri.tryParse(referenceUrl);
      final reviewerId = rawReview['reviewerId'] as String? ?? '';
      final qualifications = rawReview['qualifications'] as String? ?? '';
      final attribution = (value['attribution'] as String? ?? '').trim();
      final license = (value['license'] as String? ?? '').trim();
      final redistributableLicense = const {
        'CC BY-SA 3.0',
        'CC BY-SA 4.0',
        'CC0 1.0',
      }.contains(license.trim());
      if (reviewedAt == null ||
          !RegExp(r'T.*(?:Z|[+-]\d{2}:\d{2})$').hasMatch(reviewedAtText) ||
          reviewerId.trim().isEmpty ||
          qualifications.trim().isEmpty ||
          reviewedAt.isAfter(DateTime.now().toUtc()) ||
          referenceUri == null ||
          referenceUri.scheme != 'https' ||
          referenceUri.host.isEmpty ||
          referenceUri.userInfo.isNotEmpty ||
          attribution.trim().isEmpty ||
          !redistributableLicense)
        return null;

      final frames = <TechniqueFrame>[];
      for (final rawFrame in rawFrames) {
        if (rawFrame is! Map) return null;
        final label = rawFrame['label'] as String? ?? '';
        final cue = rawFrame['cue'] as String? ?? '';
        final rawJoints = rawFrame['joints'];
        final rawEquipment = rawFrame['equipment'] ?? const [];
        if (label.trim().isEmpty ||
            cue.trim().isEmpty ||
            rawJoints is! Map ||
            rawEquipment is! List)
          return null;
        final joints = <String, TechniquePoint>{};
        for (final joint in requiredJoints) {
          final point = _point(rawJoints[joint]);
          if (point == null) return null;
          joints[joint] = point;
        }
        final equipment = <TechniqueStroke>[];
        for (final rawStroke in rawEquipment) {
          if (rawStroke is! Map) return null;
          final type = rawStroke['type'];
          final start = _point(rawStroke['start']);
          final end = _point(rawStroke['end']);
          if (!const {'barbell', 'dumbbell', 'cable', 'band'}.contains(type) ||
              start == null ||
              end == null)
            return null;
          equipment.add(
            TechniqueStroke(type: type as String, start: start, end: end),
          );
        }
        frames.add(
          TechniqueFrame(
            label: label.trim(),
            cue: cue.trim(),
            joints: joints,
            equipment: equipment,
          ),
        );
      }
      final equipmentCount = frames.first.equipment.length;
      for (final frame in frames.skip(1)) {
        if (frame.equipment.length != equipmentCount) return null;
        for (var index = 0; index < equipmentCount; index++) {
          if (frame.equipment[index].type != frames.first.equipment[index].type)
            return null;
        }
      }
      return ExerciseTechniqueAnimation(
        view: view as String,
        cycleSeconds: cycleSeconds,
        frames: frames,
        review: TechniqueAnimationReview(
          reviewerId: reviewerId,
          qualifications: qualifications,
          reviewedAt: reviewedAt,
          referenceUrl: referenceUrl,
        ),
        attribution: attribution,
        license: license,
      );
    } catch (_) {
      return null;
    }
  }

  static TechniquePoint? _point(Object? value) {
    if (value is! List ||
        value.length != 2 ||
        value[0] is! num ||
        value[1] is! num)
      return null;
    final x = (value[0] as num).toDouble();
    final y = (value[1] as num).toDouble();
    if (!x.isFinite || !y.isFinite || x < 0 || x > 1 || y < 0 || y > 1)
      return null;
    return TechniquePoint(x, y);
  }
}
