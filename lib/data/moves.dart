import '../ui/coach.dart';

/// Every animated movement. library.json names one per exercise, followed by
/// what changes: what is held, "one" for a single arm, or "back" for a bar
/// across the shoulders. For example "curl:db:one".
Move? moveFor(String? key) {
  if (key == null) return null;
  final parts = key.split(':'), base = moves[parts.first];
  if (base == null || parts.length < 2) return base;
  return _made[key] ??= base.variant(parts.skip(1).toList());
}

final _made = <String, Move>{};

const _plankFeet = Limb.at(-103, 15);

final moves = <String, Move>{
  // Squats and lunges
  'squat': const Move([
    (Pose(x: -2, y: 92, lean: 6, arm: Limb.body(-9, -1, 1)), .9, 'Drive up'),
    (Pose(x: -2, y: 92, lean: 6, arm: Limb.body(-9, -1, 1)), .5, 'Breathe in'),
    (Pose(x: -28, y: 47, lean: 38, head: -22, arm: Limb.body(-9, -1, 1)), 1.6, 'Sit down between your hips'),
    (Pose(x: -28, y: 47, lean: 38, head: -22, arm: Limb.body(-9, -1, 1)), .3, 'Stay tight'),
  ], hold: Hold.bar, backBar: true),
  'airsquat': const Move([
    (Pose(x: -1, y: 92, lean: 3, arm: Limb(12, 12)), 1, 'Stand tall'),
    (Pose(x: -1, y: 92, lean: 3, arm: Limb(12, 12)), .4, 'Breathe in'),
    (Pose(x: -29, y: 46, lean: 36, head: -22, arm: Limb(88, 2)), 1.5, 'Sit back, chest up'),
    (Pose(x: -29, y: 46, lean: 36, head: -22, arm: Limb(88, 2)), .3, 'Heels down'),
  ]),
  'goblet': const Move([
    (Pose(x: -1, y: 92, lean: 3, arm: Limb.body(17, -13)), 1, 'Drive up'),
    (Pose(x: -1, y: 92, lean: 3, arm: Limb.body(17, -13)), .4, 'Breathe in'),
    (Pose(x: -23, y: 43, lean: 22, head: -12, arm: Limb.body(17, -13)), 1.6, 'Elbows inside your knees'),
    (Pose(x: -23, y: 43, lean: 22, head: -12, arm: Limb.body(17, -13)), .3, 'Stay tall'),
  ], hold: Hold.kb),
  'frontsquat': const Move([
    (Pose(x: -1, y: 92, lean: 2, arm: Limb.body(13, 2, 1)), 1, 'Drive up, elbows high'),
    (Pose(x: -1, y: 92, lean: 2, arm: Limb.body(13, 2, 1)), .4, 'Breathe in'),
    (Pose(x: -23, y: 44, lean: 18, head: -10, arm: Limb.body(13, 2, 1)), 1.6, 'Knees forward, chest up'),
    (Pose(x: -23, y: 44, lean: 18, head: -10, arm: Limb.body(13, 2, 1)), .3, 'Stay tall'),
  ], hold: Hold.bar),
  'dbsquat': const Move([
    (Pose(x: -1, y: 92, lean: 3), 1, 'Stand tall'),
    (Pose(x: -1, y: 92, lean: 3), .4, 'Breathe in'),
    (Pose(x: -28, y: 47, lean: 36, head: -22, arm: Limb(2, 4)), 1.5, 'Sit back, weights by your sides'),
    (Pose(x: -28, y: 47, lean: 36, head: -22, arm: Limb(2, 4)), .3, 'Heels down'),
  ], hold: Hold.db),
  'boxsquat': const Move([
    (Pose(x: -2, y: 92, lean: 5, arm: Limb(12, 12)), 1.1, 'Stand without rocking'),
    (Pose(x: -2, y: 92, lean: 5, arm: Limb(12, 12)), .4, 'Reach back'),
    (Pose(x: -36, y: 52, lean: 36, head: -20, arm: Limb(80, 4)), 1.5, 'Lower until you touch the bench'),
    (Pose(x: -36, y: 52, lean: 30, head: -16, arm: Limb(80, 4)), .4, 'Touch, do not drop'),
  ], props: [Prop.bench(-70, -22, 41)]),
  'splitsquat': const Move([
    (Pose(x: 0, y: 86, lean: 2, leg: Limb.at(26, 7), leg2: Limb.at(-34, 12), foot2: 42), 1, 'Push through the front heel'),
    (Pose(x: 0, y: 86, lean: 2, leg: Limb.at(26, 7), leg2: Limb.at(-34, 12), foot2: 42), .4, 'Stand tall'),
    (Pose(x: -3, y: 48, lean: 5, leg: Limb.at(26, 7), leg2: Limb.at(-38, 14), foot2: 62), 1.4, 'Lower straight down'),
    (Pose(x: -3, y: 48, lean: 5, leg: Limb.at(26, 7), leg2: Limb.at(-38, 14), foot2: 62), .3, 'Back knee just off the floor'),
  ]),
  'lunge': const Move([
    (Pose(y: 93), .9, 'Push back to standing'),
    (Pose(y: 93), .4, 'Stand tall'),
    (Pose(x: 16, y: 72, lean: 4, leg: Limb.at(48, 13), leg2: Limb.at(-6, 9), foot2: 20, foot: -12), .6, 'Step forward'),
    (Pose(x: 20, y: 48, lean: 5, leg: Limb.at(49, 7), leg2: Limb.at(-15, 14), foot2: 62), .8, 'Both knees to a right angle'),
    (Pose(x: 20, y: 48, lean: 5, leg: Limb.at(49, 7), leg2: Limb.at(-15, 14), foot2: 62), .3, 'Front shin upright'),
  ]),
  'backlunge': const Move([
    (Pose(x: 0, y: 93), .9, 'Drive up through the front heel'),
    (Pose(x: 0, y: 93), .4, 'Stand tall'),
    (Pose(x: -12, y: 76, lean: 6, leg: Limb.at(0, 7), leg2: Limb.at(-40, 16), foot2: 30), .6, 'Step back'),
    (Pose(x: -24, y: 48, lean: 10, leg: Limb.at(4, 7), leg2: Limb.at(-60, 14), foot2: 62), .8, 'Lower your back knee'),
    (Pose(x: -24, y: 48, lean: 10, leg: Limb.at(4, 7), leg2: Limb.at(-60, 14), foot2: 62), .3, 'Weight on the front foot'),
  ]),
  'stepup': const Move([
    (Pose(x: -18, y: 92, lean: 4, leg: Limb.at(14, 45), leg2: Limb.at(-20, 7)), .9, 'Step down with control'),
    (Pose(x: -10, y: 92, lean: 14, leg: Limb.at(14, 45), leg2: Limb.at(-20, 9), foot2: 14), .5, 'Lean over the top foot'),
    (Pose(x: 13, y: 131, lean: 3, leg: Limb.at(14, 45), leg2: Limb.at(8, 47)), 1.1, 'Push through the top heel'),
    (Pose(x: 13, y: 131, lean: 3, leg: Limb.at(14, 45), leg2: Limb.at(8, 47)), .4, 'Stand tall'),
  ], props: [Prop.box(-2, 40, 38)]),
  'kneedrive': const Move([
    (Pose(x: -16, y: 91, lean: 6, leg: Limb.at(14, 45), leg2: Limb.at(-20, 8), arm: Limb(-30, 70), arm2: Limb(40, 70)), .9, 'Step down'),
    (Pose(x: 13, y: 131, lean: 3, leg: Limb.at(14, 45), leg2: Limb.at(58, 93), arm: Limb(38, 70), arm2: Limb(-30, 70)), .9, 'Step up and lift the knee'),
    (Pose(x: 13, y: 131, lean: 3, leg: Limb.at(14, 45), leg2: Limb.at(58, 93), arm: Limb(38, 70), arm2: Limb(-30, 70)), .4, 'Balance'),
  ], props: [Prop.box(-2, 40, 38)]),
  'sidelunge': const Move([
    (Pose(x: 0, y: 93.6, lean: 0, arm: Limb(8, 10), leg: Limb.at(12, 7), leg2: Limb.at(12, 7)), .9, 'Push back to the middle'),
    (Pose(x: 30, y: 55, lean: 14, arm: Limb(20, 30), arm2: Limb(20, 30), leg: Limb.at(48, 7), leg2: Limb.at(32, 7)), 1.1, 'Sit into one hip'),
    (Pose(x: 0, y: 93.6, lean: 0, arm: Limb(8, 10), leg: Limb.at(12, 7), leg2: Limb.at(12, 7)), .9, 'Push back to the middle'),
    (Pose(x: -30, y: 55, lean: -14, arm: Limb(20, 30), arm2: Limb(20, 30), leg: Limb.at(32, 7), leg2: Limb.at(48, 7)), 1.1, 'Now the other side'),
  ], front: true),
  'plie': const Move([
    (Pose(x: 0, y: 84, lean: 0, arm: Limb.at(5, 46), leg: Limb.at(38, 7)), 1.1, 'Squeeze up'),
    (Pose(x: 0, y: 50, lean: 0, arm: Limb.at(5, 22), leg: Limb.at(38, 7)), 1.5, 'Knees out over your toes'),
    (Pose(x: 0, y: 50, lean: 0, arm: Limb.at(5, 22), leg: Limb.at(38, 7)), .3, 'Chest up'),
  ], front: true, hold: Hold.db),
  'wallsit': const Move([
    (Pose(x: -31, y: 50, lean: 0, arm: Limb(40, 50), leg: Limb.at(14, 7)), 1.8, 'Breathe in'),
    (Pose(x: -31, y: 51, lean: 0, arm: Limb(40, 50), leg: Limb.at(14, 7), arch: 1), 1.8, 'Breathe out and hold'),
  ], props: [Prop.pad(-45, 4, -45, 130)]),
  'jump': const Move([
    (Pose(x: -24, y: 54, lean: 38, head: -18, arm: Limb(-40, 10)), .7, 'Load your hips'),
    (Pose(x: 2, y: 95, lean: 4, arm: Limb(150, 6), foot: 40, leg: Limb.at(0, 13)), .22, 'Explode up'),
    (Pose(x: 3, y: 122, lean: 2, arm: Limb(168, 4), foot: 55, leg: Limb.at(1, 38)), .24, 'Reach tall'),
    (Pose(x: 2, y: 94, lean: 5, arm: Limb(100, 6), foot: 12, leg: Limb.at(0, 9)), .24, 'Land softly'),
    (Pose(x: -16, y: 68, lean: 28, head: -14, arm: Limb(20, 10)), .3, 'Absorb it'),
  ]),
  'boxjump': const Move([
    (Pose(x: -44, y: 60, lean: 36, head: -16, arm: Limb(-40, 10), leg: Limb.at(-26, 7)), .7, 'Load your hips'),
    (Pose(x: -20, y: 104, lean: 10, arm: Limb(120, 10), leg: Limb.at(-24, 22), foot: 45), .24, 'Jump'),
    (Pose(x: 14, y: 112, lean: 24, arm: Limb(90, 10), leg: Limb.at(28, 58)), .26, 'Tuck your knees'),
    (Pose(x: 14, y: 92, lean: 30, head: -12, arm: Limb(60, 10), leg: Limb.at(30, 47)), .26, 'Land softly'),
    (Pose(x: 28, y: 132, lean: 3, leg: Limb.at(30, 47)), .7, 'Stand up'),
    (Pose(x: -30, y: 92, lean: 4, leg: Limb.at(-28, 7)), 1, 'Step back down'),
  ], props: [Prop.box(12, 56, 40)]),
  'pistol': const Move([
    (Pose(x: 0, y: 93, lean: 3, arm: Limb(60, 6), leg2: Limb(16, 0)), 1.2, 'Drive up'),
    (Pose(x: -24, y: 40, lean: 38, head: -20, arm: Limb(90, 2), leg2: Limb(76, 0), foot2: -30), 1.8, 'One leg, free leg forward'),
    (Pose(x: -24, y: 40, lean: 38, head: -20, arm: Limb(90, 2), leg2: Limb(76, 0), foot2: -30), .2, 'Stay balanced'),
  ]),
  'legextension': const Move([
    (Pose(x: -20, y: 58, lean: -8, arm: Limb.at(-24, 48), leg: Limb(88, 92), foot: 0), 1.5, 'Lower slowly'),
    (Pose(x: -20, y: 58, lean: -8, arm: Limb.at(-24, 48), leg: Limb(88, 4), foot: -70), 1, 'Straighten your knees'),
    (Pose(x: -20, y: 58, lean: -8, arm: Limb.at(-24, 48), leg: Limb(88, 4), foot: -70), .4, 'Squeeze'),
  ], props: [Prop.bench(-38, 14, 48), Prop.pad(-38, 56, -48, 112)]),

  // Hinges
  'deadlift': const Move([
    (Pose(x: 0, y: 93, lean: 0, arm: Limb(4, 2)), 1.1, 'Push the floor away'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb(4, 2)), .4, 'Stand tall'),
    (Pose(x: -28, y: 62, lean: 60, head: -26, arm: Limb.at(13, 20)), 1.5, 'Hips back, bar close'),
    (Pose(x: -28, y: 62, lean: 60, head: -26, arm: Limb.at(13, 20)), .4, 'Brace'),
  ], hold: Hold.bar),
  'rdl': const Move([
    (Pose(x: 0, y: 93, lean: 1, arm: Limb(4, 2)), 1.1, 'Squeeze your glutes'),
    (Pose(x: 0, y: 93, lean: 1, arm: Limb(4, 2)), .3, 'Stand tall'),
    (Pose(x: -24, y: 85, lean: 76, head: -24, arm: Limb.at(13, 42)), 1.7, 'Push your hips back'),
    (Pose(x: -24, y: 85, lean: 76, head: -24, arm: Limb.at(13, 42)), .2, 'Feel the stretch'),
  ], hold: Hold.bar),
  'singlerdl': const Move([
    (Pose(x: 0, y: 93, lean: 1, arm: Limb(4, 2), leg2: Limb(-4, 6)), 1.2, 'Stand tall'),
    (Pose(x: -6, y: 91, lean: 80, head: -22, arm: Limb(2, 2), leg2: Limb(-84, 4), foot2: 80), 1.7, 'Tip forward, back leg long'),
    (Pose(x: -6, y: 91, lean: 80, head: -22, arm: Limb(2, 2), leg2: Limb(-84, 4), foot2: 80), .3, 'Hips level'),
  ], hold: Hold.kb),
  'goodmorning': const Move([
    (Pose(x: 0, y: 93, lean: 3, arm: Limb.body(-9, -1, 1)), 1.1, 'Drive your hips forward'),
    (Pose(x: 0, y: 93, lean: 3, arm: Limb.body(-9, -1, 1)), .3, 'Stand tall'),
    (Pose(x: -24, y: 86, lean: 74, head: -24, arm: Limb.body(-9, -1, 1)), 1.7, 'Push your hips back'),
  ], hold: Hold.bar, backBar: true),
  'swing': const Move([
    (Pose(x: -24, y: 78, lean: 62, head: -20, arm: Limb(-34, 2)), .6, 'Hike it back'),
    (Pose(x: 2, y: 93, lean: -3, arm: Limb(92, 2)), .5, 'Snap your hips'),
    (Pose(x: 2, y: 93, lean: -3, arm: Limb(94, 2)), .15, 'Let it float'),
  ], hold: Hold.kb),
  'pullthrough': const Move([
    (Pose(x: -22, y: 80, lean: 64, head: -20, arm: Limb(-40, 2)), 1.4, 'Hips back'),
    (Pose(x: 2, y: 93, lean: -2, arm: Limb(10, 2)), .9, 'Squeeze your glutes'),
    (Pose(x: 2, y: 93, lean: -2, arm: Limb(10, 2)), .4, 'Stand tall'),
  ], hold: Hold.rope, props: [Prop.cable(-78, 10)]),
  'backextension': const Move([
    (Pose(x: 0, y: 70, lean: 150, head: -10, arm: Limb.body(9, -14), leg: Limb(-48, 0), foot: 40), 1.6, 'Lower with a flat back'),
    (Pose(x: 0, y: 70, lean: 50, head: -8, arm: Limb.body(9, -14), leg: Limb(-48, 0), foot: 40), 1.1, 'Lift to a straight line'),
    (Pose(x: 0, y: 70, lean: 50, head: -8, arm: Limb.body(9, -14), leg: Limb(-48, 0), foot: 40), .4, 'Squeeze'),
  ], props: [Prop.pad(-12, 52, 8, 58), Prop.bar(-72, 14)]),
  'superman': const Move([
    (Pose(x: 0, y: 11, lean: 90, arm: Limb(90, 0), leg: Limb(-90, 0), foot: 168), 1.2, 'Lower'),
    (Pose(x: 0, y: 11, lean: 74, arch: -5, head: -10, arm: Limb(104, 0), leg: Limb(-102, 0), foot: 172), .9, 'Lift your chest and legs'),
    (Pose(x: 0, y: 11, lean: 74, arch: -5, head: -10, arm: Limb(104, 0), leg: Limb(-102, 0), foot: 172), .8, 'Hold'),
  ]),
  'birddog': const Move([
    (Pose(x: -14, y: 50, lean: 78, head: 4, arm: Limb(0, 2), arm2: Limb(0, 2), leg: Limb(4, 92), leg2: Limb(4, 92), foot: 172), 1, 'Hands under your shoulders'),
    (Pose(x: -14, y: 50, lean: 78, head: -6, arm: Limb(0, 2), arm2: Limb(92, 0), leg: Limb(-84, 0), leg2: Limb(4, 92), foot: 90, foot2: 172), 1.1, 'Reach long with the opposite arm and leg'),
    (Pose(x: -14, y: 50, lean: 78, head: -6, arm: Limb(0, 2), arm2: Limb(92, 0), leg: Limb(-84, 0), leg2: Limb(4, 92), foot: 90, foot2: 172), .8, 'Hold, hips level'),
    (Pose(x: -14, y: 50, lean: 78, head: 4, arm: Limb(0, 2), arm2: Limb(0, 2), leg: Limb(4, 92), leg2: Limb(4, 92), foot: 172), 1, 'Hands under your shoulders'),
    (Pose(x: -14, y: 50, lean: 78, head: -6, arm: Limb(92, 0), arm2: Limb(0, 2), leg: Limb(4, 92), leg2: Limb(-84, 0), foot: 172, foot2: 90), 1.1, 'Now the other side'),
    (Pose(x: -14, y: 50, lean: 78, head: -6, arm: Limb(92, 0), arm2: Limb(0, 2), leg: Limb(4, 92), leg2: Limb(-84, 0), foot: 172, foot2: 90), .8, 'Hold, hips level'),
  ]),

  // More lifts
  'ohsquat': const Move([
    (Pose(x: -1, y: 92, lean: 3, arm: Limb(178, 0)), 1.1, 'Drive up, arms locked'),
    (Pose(x: -1, y: 92, lean: 3, arm: Limb(178, 0)), .4, 'Breathe in'),
    (Pose(x: -24, y: 46, lean: 26, head: -20, arm: Limb(184, 0)), 1.7, 'Sit down, bar over your feet'),
    (Pose(x: -24, y: 46, lean: 26, head: -20, arm: Limb(184, 0)), .3, 'Stay tall'),
  ], hold: Hold.bar),
  'legcurl': const Move([
    (Pose(x: 0, y: 52, lean: 88, arm: Limb.at(50, 30), leg: Limb(-88, 2), foot: 110), 1.6, 'Lower slowly'),
    (Pose(x: 0, y: 52, lean: 88, arm: Limb.at(50, 30), leg: Limb(-88, 118), foot: 220), 1, 'Pull your heels to your glutes'),
    (Pose(x: 0, y: 52, lean: 88, arm: Limb.at(50, 30), leg: Limb(-88, 118), foot: 220), .4, 'Squeeze'),
  ], props: [Prop.bench(-34, 58, 41)]),
  'flyfront': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(86, 0), leg: Limb.at(13, 7)), 1.5, 'Open until you feel a stretch'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(6, 129, 3), leg: Limb.at(13, 7)), 1, 'Bring your hands together'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(6, 129, 3), leg: Limb.at(13, 7)), .4, 'Squeeze your chest'),
  ], front: true, hold: Hold.rope),
  'inclinepress': const Move([
    (Pose(x: -10, y: 52, lean: -46, head: 14, arm: Limb(178, 0), leg: Limb.at(32, 7)), 1, 'Press up'),
    (Pose(x: -10, y: 52, lean: -46, head: 14, arm: Limb(178, 0), leg: Limb.at(32, 7)), .3, 'Arms straight'),
    (Pose(x: -10, y: 52, lean: -46, head: 14, arm: Limb.body(15, -8), leg: Limb.at(32, 7)), 1.5, 'Lower to your upper chest'),
  ], hold: Hold.db, props: [Prop.bench(-22, 12, 42), Prop.pad(-22, 46, -68, 92)]),
  'seatedpress': const Move([
    (Pose(x: -14, y: 53, lean: -4, arm: Limb.body(12, 6), leg: Limb.at(28, 7)), 1.5, 'Lower to your shoulders'),
    (Pose(x: -14, y: 53, lean: -4, arm: Limb(177, 0), leg: Limb.at(28, 7)), 1, 'Press overhead'),
    (Pose(x: -14, y: 53, lean: -4, arm: Limb(177, 0), leg: Limb.at(28, 7)), .3, 'Back against the pad'),
  ], hold: Hold.db, props: [Prop.bench(-32, 10, 43), Prop.pad(-30, 48, -35, 108)]),
  'preacher': const Move([
    (Pose(x: -26, y: 56, lean: 16, arm: Limb(46, 10), leg: Limb.at(10, 7)), 1.6, 'Lower almost straight'),
    (Pose(x: -26, y: 56, lean: 16, arm: Limb(46, 104), leg: Limb.at(10, 7)), 1, 'Curl up, arms on the pad'),
    (Pose(x: -26, y: 56, lean: 16, arm: Limb(46, 104), leg: Limb.at(10, 7)), .3, 'Squeeze'),
  ], hold: Hold.ez, props: [Prop.bench(-46, -10, 45), Prop.pad(2, 88, 24, 66), Prop.pad(13, 70, 13, 6)]),
  'clean': const Move([
    (Pose(x: -28, y: 62, lean: 60, head: -26, arm: Limb.at(13, 22)), 1.6, 'Set your back flat'),
    (Pose(x: -10, y: 82, lean: 24, head: -8, arm: Limb.at(9, 76)), .6, 'Push the floor away'),
    (Pose(x: 2, y: 97, lean: -2, arm: Limb.at(10, 112), leg: Limb.at(2, 12), foot: 26), .25, 'Jump and shrug'),
    (Pose(x: -18, y: 66, lean: 14, arm: Limb.body(13, -2)), .35, 'Drop under and catch'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(13, -2)), .8, 'Stand up'),
  ], hold: Hold.bar),
  'cleanpress': const Move([
    (Pose(x: -28, y: 62, lean: 60, head: -26, arm: Limb.at(13, 22)), 1.6, 'Set your back flat'),
    (Pose(x: 2, y: 97, lean: -2, arm: Limb.at(10, 112), leg: Limb.at(2, 12), foot: 26), .55, 'Drive up and shrug'),
    (Pose(x: -18, y: 66, lean: 14, arm: Limb.body(13, -2)), .35, 'Catch on your shoulders'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(13, -2)), .8, 'Stand up'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(3, 54)), .7, 'Press overhead'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(3, 54)), .4, 'Hold it steady'),
  ], hold: Hold.bar),
  'snatch': const Move([
    (Pose(x: -28, y: 62, lean: 60, head: -26, arm: Limb.at(13, 22)), 1.7, 'Set your back flat'),
    (Pose(x: 2, y: 97, lean: -2, arm: Limb.at(12, 118), leg: Limb.at(2, 12), foot: 26), .6, 'Pull it close to your body'),
    (Pose(x: -18, y: 64, lean: 14, arm: Limb.body(6, 53)), .4, 'Punch up and catch overhead'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(3, 54)), .9, 'Stand tall'),
  ], hold: Hold.bar),
  'chop': const Move([
    (Pose(x: 4, y: 92, lean: 6, arm: Limb.at(30, 166, 2), arm2: Limb.at(-26, 164, 2), leg: Limb.at(18, 7), turn: .6), 1.3, 'Reach high to one side'),
    (Pose(x: -5, y: 84, lean: -8, arm: Limb.at(-24, 84, 2), arm2: Limb.at(28, 82, 2), leg: Limb.at(18, 7), turn: -.6), .9, 'Chop down across your body'),
    (Pose(x: -5, y: 84, lean: -8, arm: Limb.at(-24, 84, 2), arm2: Limb.at(28, 82, 2), leg: Limb.at(18, 7), turn: -.6), .3, 'Arms long, hips turn too'),
  ], front: true, hold: Hold.rope, props: [Prop.cable(66, 186)]),
  'burpee': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(10, 8)), .4, 'Stand tall'),
    (Pose(x: -14, y: 42, lean: 62, head: -14, arm: Limb.at(30, 5), leg: Limb.at(0, 13), foot: 34), .5, 'Hands to the floor'),
    (Pose(x: -18, y: 37, lean: 66, arm: Limb.at(30, 5), leg: Limb.at(-99, 15), foot: 62), .35, 'Jump your feet back'),
    (Pose(x: -18, y: 37, lean: 66, arm: Limb.at(30, 5), leg: Limb.at(-99, 15), foot: 62), .25, 'Body in one line'),
    (Pose(x: -14, y: 42, lean: 62, head: -14, arm: Limb.at(30, 5), leg: Limb.at(0, 13), foot: 34), .35, 'Feet back in'),
    (Pose(x: 2, y: 120, lean: 2, arm: Limb(168, 4), leg: Limb.at(0, 36), foot: 52), .45, 'Jump and reach'),
    (Pose(x: -6, y: 82, lean: 10, arm: Limb(60, 10), leg: Limb.at(0, 7)), .3, 'Land softly'),
  ]),

  // Glutes and hips
  'bridge': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.at(3, 5, 1), leg: Limb.at(40, 7)), 1.3, 'Lower slowly'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(8, 5, 1), leg: Limb.at(40, 7)), 1, 'Drive through your heels'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(8, 5, 1), leg: Limb.at(40, 7)), .6, 'Squeeze your glutes'),
  ]),
  'barbridge': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.at(1, 27), leg: Limb.at(40, 7)), 1.3, 'Lower slowly'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(3, 52), leg: Limb.at(40, 7)), 1, 'Drive the bar up with your hips'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(3, 52), leg: Limb.at(40, 7)), .6, 'Squeeze your glutes'),
  ], hold: Hold.bar),
  'onelegbridge': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.at(3, 5, 1), leg: Limb.at(40, 7), leg2: Limb(120, 10), foot2: -60), 1.3, 'Lower slowly'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(8, 5, 1), leg: Limb.at(40, 7), leg2: Limb(120, 6), foot2: -60), 1, 'Push through one heel'),
    (Pose(x: 2, y: 37, lean: -119, head: 22, arm: Limb.at(8, 5, 1), leg: Limb.at(40, 7), leg2: Limb(120, 6), foot2: -60), .5, 'Hips level'),
  ]),
  'kickback': const Move([
    (Pose(x: -14, y: 50, lean: 78, head: 0, arm: Limb(0, 2), leg: Limb(44, 128), leg2: Limb(4, 92), foot: 176, foot2: 172), 1.2, 'Bring the knee in'),
    (Pose(x: -14, y: 50, lean: 78, head: 0, arm: Limb(0, 2), leg: Limb(-96, 78), leg2: Limb(4, 92), foot: 182, foot2: 172), .9, 'Push your heel to the ceiling'),
    (Pose(x: -14, y: 50, lean: 78, head: 0, arm: Limb(0, 2), leg: Limb(-96, 78), leg2: Limb(4, 92), foot: 182, foot2: 172), .4, 'Squeeze'),
  ]),
  'standkick': const Move([
    (Pose(x: -2, y: 93, lean: 14, head: -6, arm: Limb.at(46, 100), leg: Limb(8, 6), leg2: Limb.at(0, 7)), 1.2, 'Return slowly'),
    (Pose(x: -2, y: 93, lean: 20, head: -10, arm: Limb.at(46, 100), leg: Limb(-46, 4), leg2: Limb.at(0, 7), foot: 46, foot2: 0), .9, 'Push one leg back'),
    (Pose(x: -2, y: 93, lean: 20, head: -10, arm: Limb.at(46, 100), leg: Limb(-46, 4), leg2: Limb.at(0, 7), foot: 46, foot2: 0), .4, 'Squeeze your glute'),
  ], props: [Prop.pad(48, 4, 48, 118)]),
  'sideleg': const Move([
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(8, -42), leg: Limb(3, 0), leg2: Limb.at(9, 7)), 1.2, 'Lower slowly'),
    (Pose(x: -3, y: 93, lean: -3, arm: Limb.body(8, -42), leg: Limb(42, 0), leg2: Limb.at(9, 7)), .9, 'Lift one leg out to the side'),
    (Pose(x: -3, y: 93, lean: -3, arm: Limb.body(8, -42), leg: Limb(42, 0), leg2: Limb.at(9, 7)), .3, 'Stay upright'),
  ], front: true),
  'lateralstep': const Move([
    (Pose(x: -14, y: 72, lean: 0, arm: Limb.body(-8, -18), leg: Limb.at(6, 7), leg2: Limb.at(34, 7)), .5, 'Stay low'),
    (Pose(x: 4, y: 72, lean: 0, arm: Limb.body(-8, -18), leg: Limb.at(34, 14), leg2: Limb.at(34, 7)), .4, 'Step out wide'),
    (Pose(x: 14, y: 72, lean: 0, arm: Limb.body(-8, -18), leg: Limb.at(36, 7), leg2: Limb.at(6, 12)), .5, 'Follow, keep tension'),
    (Pose(x: -4, y: 72, lean: 0, arm: Limb.body(-8, -18), leg: Limb.at(34, 7), leg2: Limb.at(34, 14)), .4, 'And back'),
  ], front: true),

  // Hamstrings and calves
  'calfraise': const Move([
    (Pose(x: 2, y: 93, lean: 1), 1.2, 'Lower your heels'),
    (Pose(x: 8, y: 104, lean: 1, leg: Limb.at(6, 18), foot: 42), .8, 'Rise onto your toes'),
    (Pose(x: 8, y: 104, lean: 1, leg: Limb.at(6, 18), foot: 42), .5, 'Pause at the top'),
  ]),
  'seatedcalf': const Move([
    (Pose(x: -22, y: 52, lean: 4, arm: Limb.at(16, 60), leg: Limb.at(22, 7)), 1.2, 'Let your heels drop'),
    (Pose(x: -22, y: 52, lean: 4, arm: Limb.at(16, 70), leg: Limb.at(22, 18), foot: 40), .8, 'Push up through your toes'),
    (Pose(x: -22, y: 52, lean: 4, arm: Limb.at(16, 70), leg: Limb.at(22, 18), foot: 40), .4, 'Pause'),
  ], hold: Hold.db, props: [Prop.bench(-44, -2, 42)]),
  'nordic': const Move([
    (Pose(x: -4, y: 50, lean: 2, arm: Limb.body(13, -14), leg: Limb(0, 90), foot: 172), 1.1, 'Pull yourself back'),
    (Pose(x: 28, y: 40, lean: 42, arm: Limb.body(17, -10), leg: Limb(-38, 52), foot: 172), 2.4, 'Lower as slowly as you can'),
  ], props: [Prop.bar(-42, 18)]),

  // Push-ups and floor presses
  'pushup': const Move([
    (Pose(x: -22, y: 37, lean: 66, arm: Limb.at(26, 4), leg: _plankFeet, foot: 62), 1, 'Push the floor away'),
    (Pose(x: -18, y: 14, lean: 85, arm: Limb.at(26, 4), leg: _plankFeet, foot: 70), 1.3, 'Lower as one straight line'),
    (Pose(x: -18, y: 14, lean: 85, arm: Limb.at(26, 4), leg: _plankFeet, foot: 70), .2, 'Elbows at 45 degrees'),
  ]),
  'inclinepushup': const Move([
    (Pose(x: -18, y: 60, lean: 46, arm: Limb.at(38, 44), leg: Limb.at(-87, 13), foot: 40), 1, 'Push away'),
    (Pose(x: -9, y: 45, lean: 58, arm: Limb.at(38, 44), leg: Limb.at(-87, 13), foot: 46), 1.3, 'Chest to the bench'),
  ], props: [Prop.bench(28, 78, 41)]),
  'declinepushup': const Move([
    (Pose(x: -22, y: 48, lean: 88, arm: Limb.at(27, 4), leg: Limb.at(-108, 46), foot: 84), 1, 'Push the floor away'),
    (Pose(x: -23, y: 32, lean: 104, arm: Limb.at(27, 4), leg: Limb.at(-108, 46), foot: 88), 1.3, 'Lower as one line'),
  ], props: [Prop.bench(-134, -92, 38)]),
  'kneepushup': const Move([
    (Pose(x: -18, y: 34, lean: 66, arm: Limb.at(30, 4), leg: Limb(-58, 62), foot: 205), 1, 'Push the floor away'),
    (Pose(x: -14, y: 18, lean: 84, arm: Limb.at(30, 4), leg: Limb(-76, 46), foot: 205), 1.3, 'Straight from knees to head'),
  ]),
  'pikepushup': const Move([
    (Pose(x: -20, y: 78, lean: 128, head: 10, arm: Limb.at(42, 4), leg: Limb.at(-72, 14), foot: 46), 1, 'Press back up'),
    (Pose(x: -14, y: 72, lean: 146, head: -16, arm: Limb.at(42, 4), leg: Limb.at(-72, 14), foot: 52), 1.4, 'Head down between your hands'),
  ]),
  'pushuptoside': const Move([
    (Pose(x: -18, y: 14, lean: 85, arm: Limb.at(26, 4), leg: _plankFeet, foot: 70), 1, 'Lower down'),
    (Pose(x: -22, y: 36, lean: 66, arm: Limb.at(26, 4), leg: _plankFeet, foot: 62), .8, 'Push up'),
    (Pose(x: -22, y: 37, lean: 66, arm: Limb(176, 0), arm2: Limb.at(26, 4), leg: _plankFeet, foot: 62), .9, 'Open up and reach'),
    (Pose(x: -22, y: 36, lean: 66, arm: Limb.at(26, 4), leg: _plankFeet, foot: 62), .8, 'Hand back down'),
  ]),
  'floorpress': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(54, -2), leg: Limb.at(42, 7)), 1, 'Press up'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(54, -2), leg: Limb.at(42, 7)), .3, 'Arms straight'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(20, -20), leg: Limb.at(42, 7)), 1.4, 'Elbows to the floor'),
  ], hold: Hold.db),
  'benchpress': const Move([
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(54, -2), leg: Limb.at(34, 7)), 1, 'Press up'),
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(54, -2), leg: Limb.at(34, 7)), .3, 'Arms straight'),
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(13, -15), leg: Limb.at(34, 7)), 1.5, 'Lower to your chest'),
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(13, -15), leg: Limb.at(34, 7)), .2, 'Stay tight'),
  ], hold: Hold.bar, props: [Prop.bench(-74, 10, 41)]),
  'declinepress': const Move([
    (Pose(x: 0, y: 62, lean: -108, arm: Limb.body(54, -6), leg: Limb(70, 62), foot: 2), 1, 'Press up'),
    (Pose(x: 0, y: 62, lean: -108, arm: Limb.body(13, -22), leg: Limb(70, 62), foot: 2), 1.5, 'Lower to your lower chest'),
    (Pose(x: 0, y: 62, lean: -108, arm: Limb.body(13, -22), leg: Limb(70, 62), foot: 2), .2, 'Stay tight'),
  ], hold: Hold.bar, props: [Prop.pad(-66, 33, 6, 54), Prop.pad(10, 54, 36, 46)]),
  'pullover': const Move([
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(52, 2), leg: Limb.at(34, 7)), 1.2, 'Pull it back over your chest'),
    (Pose(x: 0, y: 51, lean: -90, arm: Limb.body(16, 50), leg: Limb.at(34, 7)), 1.7, 'Reach back, ribs down'),
  ], hold: Hold.db, props: [Prop.bench(-70, 10, 41)]),
  'cablepress': const Move([
    (Pose(x: -4, y: 88, lean: 10, arm: Limb.body(10, -8), leg: Limb.at(18, 7), leg2: Limb.at(-26, 10), foot2: 24), 1.4, 'Let your hands come back'),
    (Pose(x: -4, y: 88, lean: 12, arm: Limb.body(54, -6), leg: Limb.at(18, 7), leg2: Limb.at(-26, 10), foot2: 24), .9, 'Press forward'),
    (Pose(x: -4, y: 88, lean: 12, arm: Limb.body(54, -6), leg: Limb.at(18, 7), leg2: Limb.at(-26, 10), foot2: 24), .3, 'Squeeze your chest'),
  ], hold: Hold.rope, props: [Prop.cable(-74, 128)]),
  'ballpass': const Move([
    (Pose(x: -2, y: 88, lean: 4, arm: Limb.body(13, -10), leg: Limb.at(8, 7), leg2: Limb.at(-10, 7)), .7, 'Load at your chest'),
    (Pose(x: 2, y: 89, lean: 10, arm: Limb.body(54, -2), leg: Limb.at(8, 7), leg2: Limb.at(-10, 7)), .25, 'Throw it hard'),
    (Pose(x: 2, y: 89, lean: 10, arm: Limb.body(54, -2), leg: Limb.at(8, 7), leg2: Limb.at(-10, 7)), .4, 'Follow through'),
  ], hold: Hold.ball),

  // Dips
  'benchdip': const Move([
    (Pose(x: 12, y: 46, lean: 2, arm: Limb.at(-5, 42), leg: Limb.at(66, 8), foot: -30), 1, 'Push up'),
    (Pose(x: 14, y: 22, lean: 6, arm: Limb.at(-5, 42), leg: Limb.at(66, 8), foot: -30), 1.3, 'Lower until your elbows are square'),
  ], props: [Prop.bench(-46, 0, 38)]),
  'dip': const Move([
    (Pose(x: 0, y: 104, lean: 6, arm: Limb.at(4, 98), leg: Limb(4, 70), foot: 60), 1, 'Press up'),
    (Pose(x: -4, y: 76, lean: 16, arm: Limb.at(4, 98), leg: Limb(8, 74), foot: 60), 1.4, 'Lower with control'),
  ], props: [Prop.pad(-14, 95, 40, 95)]),

  // Pulling
  'chinup': const Move([
    (Pose(x: -2, y: 68, lean: 2, arm: Limb.at(6, 172), leg: Limb(6, 34), foot: 50), 1.5, 'Lower until your arms are straight'),
    (Pose(x: -8, y: 106, lean: -8, head: -4, arm: Limb.at(6, 172), leg: Limb(16, 44), foot: 50), 1.1, 'Pull your chest to the bar'),
    (Pose(x: -8, y: 106, lean: -8, head: -4, arm: Limb.at(6, 172), leg: Limb(16, 44), foot: 50), .3, 'Chin over'),
  ], props: [Prop.bar(6, 173)], floor: false),
  'scappull': const Move([
    (Pose(x: 0, y: 68, lean: 2, arm: Limb.at(6, 172), leg: Limb(6, 30), foot: 50), 1.2, 'Relax your shoulders'),
    (Pose(x: 0, y: 76, lean: -2, arm: Limb.at(6, 172), leg: Limb(6, 30), foot: 50), .9, 'Pull your shoulders down, arms straight'),
    (Pose(x: 0, y: 76, lean: -2, arm: Limb.at(6, 172), leg: Limb(6, 30), foot: 50), .5, 'Hold'),
  ], props: [Prop.bar(6, 173)], floor: false),
  'invertedrow': const Move([
    (Pose(x: 6, y: 26, lean: -66, arm: Limb.at(-40, 94), leg: Limb.at(88, 8), foot: -46), 1.3, 'Lower with straight legs'),
    (Pose(x: 8, y: 42, lean: -52, arm: Limb.at(-40, 94), leg: Limb.at(88, 8), foot: -40), 1, 'Pull your chest to the bar'),
    (Pose(x: 8, y: 42, lean: -52, arm: Limb.at(-40, 94), leg: Limb.at(88, 8), foot: -40), .3, 'Squeeze'),
  ], props: [Prop.bar(-40, 95)]),
  'bentrow': const Move([
    (Pose(x: -24, y: 80, lean: 62, head: -22, arm: Limb(8, 2)), 1.3, 'Lower until your arms are straight'),
    (Pose(x: -24, y: 80, lean: 62, head: -22, arm: Limb.body(17, -24)), .9, 'Pull to your lower ribs'),
    (Pose(x: -24, y: 80, lean: 62, head: -22, arm: Limb.body(17, -24)), .3, 'Squeeze your back'),
  ], hold: Hold.bar),
  'seatedrow': const Move([
    (Pose(x: -20, y: 30, lean: 14, head: -8, arm: Limb.body(52, -12), leg: Limb.at(48, 24), foot: -50), 1.4, 'Reach forward'),
    (Pose(x: -20, y: 30, lean: -6, arm: Limb.body(15, -28), leg: Limb.at(48, 24), foot: -50), 1, 'Pull to your stomach'),
    (Pose(x: -20, y: 30, lean: -6, arm: Limb.body(15, -28), leg: Limb.at(48, 24), foot: -50), .3, 'Squeeze'),
  ], hold: Hold.rope, props: [Prop.bench(-46, 4, 20), Prop.cable(94, 56), Prop.pad(58, 8, 62, 34)]),
  'pulldown': const Move([
    (Pose(x: -10, y: 52, lean: -6, arm: Limb.at(10, 152), leg: Limb.at(30, 7)), 1.5, 'Let your arms reach up'),
    (Pose(x: -10, y: 52, lean: -14, arm: Limb.at(8, 104), leg: Limb.at(30, 7)), 1, 'Pull to your upper chest'),
    (Pose(x: -10, y: 52, lean: -14, arm: Limb.at(8, 104), leg: Limb.at(30, 7)), .3, 'Elbows down'),
  ], hold: Hold.rope, props: [Prop.bench(-30, 16, 42), Prop.cable(12, 190)]),
  'uprightrow': const Move([
    (Pose(y: 93, lean: 0, arm: Limb.at(9, 88), leg: Limb.at(13, 7)), 1.3, 'Lower slowly'),
    (Pose(y: 93, lean: 0, arm: Limb.at(9, 130), leg: Limb.at(13, 7)), 1, 'Lead with your elbows'),
    (Pose(y: 93, lean: 0, arm: Limb.at(9, 130), leg: Limb.at(13, 7)), .2, 'Elbows level with shoulders'),
  ], front: true, hold: Hold.bar),
  'shrug': const Move([
    (Pose(y: 91, lean: 0, arm: Limb.at(21, 86), leg: Limb.at(12, 7)), 1.2, 'Lower your shoulders'),
    (Pose(y: 93, lean: 0, arm: Limb.at(21, 96), head: 0, leg: Limb.at(12, 7)), .8, 'Lift straight up to your ears'),
    (Pose(y: 93, lean: 0, arm: Limb.at(21, 96), leg: Limb.at(12, 7)), .5, 'Hold'),
  ], front: true, hold: Hold.bar),

  // Shoulders
  'press': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(28, 143), leg: Limb.at(13, 7)), 1.4, 'Lower to your shoulders'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(21, 193), leg: Limb.at(13, 7)), 1, 'Press overhead'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(21, 193), leg: Limb.at(13, 7)), .3, 'Ribs down'),
  ], front: true, hold: Hold.bar),
  'dbpress': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(33, 142), leg: Limb.at(13, 7)), 1.4, 'Lower to ear height'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(15, 194), leg: Limb.at(13, 7)), 1, 'Press overhead'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(15, 194), leg: Limb.at(13, 7)), .3, 'Ribs down'),
  ], front: true, hold: Hold.db),
  'altpress': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(15, 194), arm2: Limb.at(33, 142), leg: Limb.at(13, 7)), 1.1, 'Press one side'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(33, 142), arm2: Limb.at(33, 142), leg: Limb.at(13, 7)), .9, 'Lower'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(33, 142), arm2: Limb.at(15, 194), leg: Limb.at(13, 7)), 1.1, 'Press the other'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(33, 142), arm2: Limb.at(33, 142), leg: Limb.at(13, 7)), .9, 'Lower'),
  ], front: true, hold: Hold.db),
  'arnold': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(15, 145), leg: Limb.at(13, 7)), 1.5, 'Palms towards you'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(34, 146), leg: Limb.at(13, 7)), .6, 'Open and turn'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(15, 194), leg: Limb.at(13, 7)), .7, 'Press overhead'),
    (Pose(y: 93.6, lean: 0, arm: Limb.at(34, 146), leg: Limb.at(13, 7)), .8, 'Lower'),
  ], front: true, hold: Hold.db),
  'pushpress': const Move([
    (Pose(x: -2, y: 93.6, lean: 0, arm: Limb.body(13, 3, 1)), .8, 'Catch on your shoulders'),
    (Pose(x: -6, y: 80, lean: 2, arm: Limb.body(13, 3, 1)), .5, 'Dip your knees'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(3, 54, 1)), .4, 'Drive it overhead'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(3, 54, 1)), .5, 'Lock out'),
  ], hold: Hold.bar),
  'thruster': const Move([
    (Pose(x: -23, y: 44, lean: 18, head: -10, arm: Limb.body(13, 2)), 1.2, 'Squat with weights at your shoulders'),
    (Pose(x: 0, y: 93, lean: 1, arm: Limb.body(13, 4)), .6, 'Drive up'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(2, 56)), .5, 'Press overhead'),
    (Pose(x: 0, y: 93, lean: 1, arm: Limb.body(13, 4)), .6, 'Back to your shoulders'),
  ], hold: Hold.db),
  'lateral': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(10, 4), leg: Limb.at(13, 7)), 1.5, 'Lower slowly'),
    (Pose(y: 93.6, lean: 0, arm: Limb(86, 4), leg: Limb.at(13, 7)), 1, 'Lift to shoulder height'),
    (Pose(y: 93.6, lean: 0, arm: Limb(86, 4), leg: Limb.at(13, 7)), .2, 'Soft elbows'),
  ], front: true, hold: Hold.db),
  'frontraise': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(10, 4)), 1.5, 'Lower slowly'),
    (Pose(y: 93, lean: -1, arm: Limb(90, 4)), 1, 'Lift to shoulder height'),
    (Pose(y: 93, lean: -1, arm: Limb(90, 4)), .2, 'No swinging'),
  ], hold: Hold.db),
  'raiseover': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(10, 4)), 1.8, 'Lower slowly'),
    (Pose(y: 93, lean: -1, arm: Limb(174, 2)), 1.3, 'Lift all the way overhead'),
  ], hold: Hold.plate),
  'pullapart': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(11, 130, 3), leg: Limb.at(13, 7)), 1.3, 'Return slowly'),
    (Pose(y: 93.6, lean: 0, arm: Limb(90, 0), leg: Limb.at(13, 7)), .9, 'Pull your hands apart'),
    (Pose(y: 93.6, lean: 0, arm: Limb(90, 0), leg: Limb.at(13, 7)), .4, 'Squeeze your shoulder blades'),
  ], front: true, hold: Hold.rope),
  'bentfly': const Move([
    (Pose(x: 0, y: 80, lean: 0, arm: Limb(-8, -4), leg: Limb.at(14, 7)), 1.4, 'Lower slowly'),
    (Pose(x: 0, y: 80, lean: 0, arm: Limb(88, 6), leg: Limb.at(14, 7)), 1, 'Open your arms wide'),
  ], front: true, hold: Hold.db),
  'armcircle': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(90, 0), leg: Limb.at(13, 7)), .5, 'Arms out'),
    (Pose(y: 93.6, lean: 0, arm: Limb(106, 0), leg: Limb.at(13, 7)), .5, 'Draw circles'),
    (Pose(y: 93.6, lean: 0, arm: Limb(90, 10), leg: Limb.at(13, 7)), .5, 'Keep your shoulders down'),
    (Pose(y: 93.6, lean: 0, arm: Limb(74, 0), leg: Limb.at(13, 7)), .5, 'Draw circles'),
  ], front: true),
  'ropes': const Move([
    (Pose(x: -16, y: 76, lean: 28, head: -12, arm: Limb.at(46, 118), arm2: Limb.at(46, 78)), .28, 'Whip one arm'),
    (Pose(x: -16, y: 76, lean: 28, head: -12, arm: Limb.at(46, 78), arm2: Limb.at(46, 118)), .28, 'Then the other'),
  ], hold: Hold.rope, props: [Prop.cable(150, 4)]),

  // Arms
  'curl': const Move([
    (Pose(y: 93, lean: 1, arm: Limb(2, 10)), 1.5, 'Lower all the way'),
    (Pose(y: 93, lean: 0, arm: Limb(10, 136)), 1, 'Curl up, elbows still'),
    (Pose(y: 93, lean: 0, arm: Limb(10, 136)), .3, 'Squeeze'),
  ], hold: Hold.bar),
  'altcurl': const Move([
    (Pose(y: 93, lean: 1, arm: Limb(10, 136), arm2: Limb(2, 10)), 1, 'Curl one arm'),
    (Pose(y: 93, lean: 1, arm: Limb(2, 10), arm2: Limb(2, 10)), 1, 'Lower'),
    (Pose(y: 93, lean: 1, arm: Limb(2, 10), arm2: Limb(10, 136)), 1, 'Curl the other'),
    (Pose(y: 93, lean: 1, arm: Limb(2, 10), arm2: Limb(2, 10)), 1, 'Lower'),
  ], hold: Hold.db),
  'seatedcurl': const Move([
    (Pose(x: -14, y: 53, lean: -2, arm: Limb(0, 10), leg: Limb.at(28, 7)), 1.5, 'Lower all the way'),
    (Pose(x: -14, y: 53, lean: -2, arm: Limb(8, 136), leg: Limb.at(28, 7)), 1, 'Curl up'),
    (Pose(x: -14, y: 53, lean: -2, arm: Limb(8, 136), leg: Limb.at(28, 7)), .3, 'Squeeze'),
  ], hold: Hold.db, props: [Prop.bench(-36, 10, 43)]),
  'inclinecurl': const Move([
    (Pose(x: -10, y: 52, lean: -42, head: 14, arm: Limb(-4, 8), leg: Limb.at(32, 7)), 1.6, 'Arms hang straight down'),
    (Pose(x: -10, y: 52, lean: -42, head: 14, arm: Limb(2, 132), leg: Limb.at(32, 7)), 1, 'Curl without moving your elbows'),
    (Pose(x: -10, y: 52, lean: -42, head: 14, arm: Limb(2, 132), leg: Limb.at(32, 7)), .3, 'Squeeze'),
  ], hold: Hold.db, props: [Prop.bench(-22, 12, 42), Prop.pad(-22, 46, -64, 96)]),
  'spidercurl': const Move([
    (Pose(x: -20, y: 66, lean: 48, head: -14, arm: Limb(0, 8), leg: Limb.at(-44, 8), foot: 30), 1.5, 'Arms hang straight down'),
    (Pose(x: -20, y: 66, lean: 48, head: -14, arm: Limb(2, 130), leg: Limb.at(-44, 8), foot: 30), 1, 'Curl up'),
    (Pose(x: -20, y: 66, lean: 48, head: -14, arm: Limb(2, 130), leg: Limb.at(-44, 8), foot: 30), .3, 'Squeeze'),
  ], hold: Hold.db, props: [Prop.pad(-18, 50, 24, 88)]),
  'concentration': const Move([
    (Pose(x: -18, y: 52, lean: 44, head: 4, arm: Limb(10, 8), arm2: Limb.at(14, 54), leg: Limb.at(24, 7)), 1.5, 'Lower all the way'),
    (Pose(x: -18, y: 52, lean: 44, head: 4, arm: Limb(10, 118), arm2: Limb.at(14, 54), leg: Limb.at(24, 7)), 1, 'Curl to your shoulder'),
    (Pose(x: -18, y: 52, lean: 44, head: 4, arm: Limb(10, 118), arm2: Limb.at(14, 54), leg: Limb.at(24, 7)), .3, 'Squeeze'),
  ], hold: Hold.db, oneHand: true, props: [Prop.bench(-42, -2, 42)]),
  'cablecurl': const Move([
    (Pose(y: 93, lean: -2, arm: Limb(12, 10)), 1.5, 'Lower all the way'),
    (Pose(y: 93, lean: -2, arm: Limb(14, 128)), 1, 'Curl up, elbows still'),
    (Pose(y: 93, lean: -2, arm: Limb(14, 128)), .3, 'Squeeze'),
  ], hold: Hold.rope, props: [Prop.cable(62, 8)]),
  'pushdown': const Move([
    (Pose(y: 92, lean: 10, arm: Limb(4, 112)), 1.4, 'Let your hands rise to your chest'),
    (Pose(y: 92, lean: 10, arm: Limb(4, 8)), .9, 'Push down, elbows still'),
    (Pose(y: 92, lean: 10, arm: Limb(4, 8)), .4, 'Squeeze'),
  ], hold: Hold.rope, props: [Prop.cable(40, 184)]),
  'overheadext': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(172, 4)), 1, 'Straighten your arms'),
    (Pose(y: 93, lean: 0, arm: Limb(172, 4)), .3, 'Squeeze'),
    (Pose(y: 93, lean: 0, arm: Limb(168, 118)), 1.5, 'Lower behind your head'),
  ], hold: Hold.db),
  'skullcrusher': const Move([
    (Pose(x: 0, y: 51, lean: -90, arm: Limb(184, 0), leg: Limb.at(34, 7)), 1, 'Straighten your arms'),
    (Pose(x: 0, y: 51, lean: -90, arm: Limb(190, 88), leg: Limb.at(34, 7)), 1.5, 'Lower towards your forehead'),
  ], hold: Hold.ez, props: [Prop.bench(-74, 10, 41)]),
  'tkickback': const Move([
    (Pose(x: -22, y: 80, lean: 64, head: -20, arm: Limb(-58, 70)), 1.3, 'Bend to a right angle'),
    (Pose(x: -22, y: 80, lean: 64, head: -20, arm: Limb(-60, 4)), .9, 'Straighten behind you'),
    (Pose(x: -22, y: 80, lean: 64, head: -20, arm: Limb(-60, 4)), .4, 'Squeeze'),
  ], hold: Hold.db),
  'wristcurl': const Move([
    (Pose(x: -18, y: 52, lean: 34, head: -8, arm: Limb.at(34, 46), leg: Limb.at(22, 7)), 1.2, 'Let your wrists drop'),
    (Pose(x: -18, y: 52, lean: 34, head: -8, arm: Limb.at(31, 58), leg: Limb.at(22, 7)), .9, 'Curl your knuckles up'),
    (Pose(x: -18, y: 52, lean: 34, head: -8, arm: Limb.at(31, 58), leg: Limb.at(22, 7)), .3, 'Squeeze'),
  ], hold: Hold.db, props: [Prop.bench(-42, -2, 42)]),
  'carry': const Move([
    (Pose(x: 0, y: 93.5, lean: 3, arm: Limb(2, 4), leg: Limb(24, 4), leg2: Limb(-22, 12), foot: -14, foot2: 30), .5, 'Walk tall'),
    (Pose(x: 0, y: 95, lean: 3, arm: Limb(2, 4), leg: Limb(0, 2), leg2: Limb(14, 48), foot2: 30), .4, 'Short, quick steps'),
    (Pose(x: 0, y: 93.5, lean: 3, arm: Limb(2, 4), leg: Limb(-22, 12), leg2: Limb(24, 4), foot: 30, foot2: -14), .5, 'Grip hard'),
    (Pose(x: 0, y: 95, lean: 3, arm: Limb(2, 4), leg: Limb(14, 48), leg2: Limb(0, 2), foot: 30), .4, 'Shoulders down'),
  ], hold: Hold.db),

  // Core
  'plank': const Move([
    (Pose(x: -20, y: 23, lean: 80, arm: Limb(0, 90), leg: Limb.at(-104, 15), foot: 66), 1.8, 'Breathe in'),
    (Pose(x: -20, y: 24, lean: 80, arch: 1.4, arm: Limb(0, 90), leg: Limb.at(-104, 15), foot: 66), 1.8, 'Breathe out and brace'),
  ]),
  'mountain': const Move([
    (Pose(x: -22, y: 42, lean: 66, arm: Limb.at(27, 4), leg: Limb.at(2, 15), leg2: Limb.at(-101, 15), foot: 50, foot2: 60), .34, 'Drive one knee in'),
    (Pose(x: -22, y: 42, lean: 66, arm: Limb.at(27, 4), leg: Limb.at(-101, 15), leg2: Limb.at(2, 15), foot: 60, foot2: 50), .34, 'Switch quickly'),
  ]),
  'crunch': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(5, 17), leg: Limb.at(40, 7)), 1.4, 'Lower slowly'),
    (Pose(x: 0, y: 11, lean: -66, arch: 5, head: 22, arm: Limb.body(5, 17), leg: Limb.at(40, 7)), .9, 'Curl your shoulders up'),
    (Pose(x: 0, y: 11, lean: -66, arch: 5, head: 22, arm: Limb.body(5, 17), leg: Limb.at(40, 7)), .4, 'Breathe out'),
  ]),
  'tabletop': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(5, 17), leg: Limb(178, 92), foot: -10), 1.4, 'Lower slowly'),
    (Pose(x: 0, y: 11, lean: -64, arch: 6, head: 22, arm: Limb.body(5, 17), leg: Limb(186, 92), foot: -10), .9, 'Bring your ribs to your hips'),
    (Pose(x: 0, y: 11, lean: -64, arch: 6, head: 22, arm: Limb.body(5, 17), leg: Limb(186, 92), foot: -10), .4, 'Breathe out'),
  ]),
  'situp': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.body(13, -8), leg: Limb.at(40, 7)), 1.5, 'Lower one bone at a time'),
    (Pose(x: 0, y: 11, lean: 8, arch: 5, head: 10, arm: Limb.body(13, -8), leg: Limb.at(40, 7)), 1.2, 'Sit all the way up'),
  ]),
  'bicycle': const Move([
    (Pose(x: 0, y: 11, lean: -62, arch: 6, head: 20, arm: Limb.body(8, 15), leg: Limb(196, 110), leg2: Limb(104, 4), foot: 0, foot2: 10), .6, 'Elbow to the opposite knee'),
    (Pose(x: 0, y: 11, lean: -62, arch: 6, head: 20, arm: Limb.body(8, 15), leg: Limb(104, 4), leg2: Limb(196, 110), foot: 10, foot2: 0), .6, 'Switch sides'),
  ]),
  'deadbug': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(180, 0), arm2: Limb(180, 0), leg: Limb(180, 92), leg2: Limb(180, 92), foot: 0), 1, 'Back flat on the floor'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(262, 0), arm2: Limb(180, 0), leg: Limb(180, 92), leg2: Limb(98, 2), foot: 0), 1.2, 'Lower the opposite arm and leg'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(180, 0), arm2: Limb(180, 0), leg: Limb(180, 92), leg2: Limb(180, 92), foot: 0), 1, 'Back to the middle'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(180, 0), arm2: Limb(262, 0), leg: Limb(98, 2), leg2: Limb(180, 92), foot: 0), 1.2, 'Now the other side'),
  ]),
  'legraise': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb(96, 2), foot: -40), 1.7, 'Lower without arching your back'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb(176, 4), foot: -70), 1.1, 'Lift your legs to the ceiling'),
  ]),
  'reversecrunch': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb(166, 92), foot: -10), 1.4, 'Lower slowly'),
    (Pose(x: -5, y: 20, lean: -104, arch: 5, head: 10, arm: Limb(80, 0), leg: Limb(216, 100), foot: -30), .9, 'Curl your hips off the floor'),
    (Pose(x: -5, y: 20, lean: -104, arch: 5, head: 10, arm: Limb(80, 0), leg: Limb(216, 100), foot: -30), .3, 'Pause'),
  ]),
  'flutter': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb(116, 2), leg2: Limb(98, 2), foot: 20), .34, 'Small, quick kicks'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb(98, 2), leg2: Limb(116, 2), foot: 20), .34, 'Lower back down'),
  ]),
  'vup': const Move([
    (Pose(x: 0, y: 11, lean: -88, arm: Limb(266, 0), leg: Limb(94, 0), foot: 10), 1.5, 'Open out long'),
    (Pose(x: 0, y: 11, lean: -36, arch: 3, arm: Limb(112, 0), leg: Limb(140, 2), foot: -30), .9, 'Fold up and reach for your toes'),
  ]),
  'legtuck': const Move([
    (Pose(x: -6, y: 52, lean: -34, arm: Limb.at(-28, 43, 1), leg: Limb(86, 8), foot: 10), 1.2, 'Stretch out'),
    (Pose(x: -6, y: 52, lean: -16, arch: 4, arm: Limb.at(-28, 43, 1), leg: Limb(134, 112), foot: 10), .9, 'Pull your knees in'),
  ], props: [Prop.bench(-50, 8, 42)]),
  'russian': const Move([
    (Pose(x: 0, y: 16, lean: 0, arm: Limb.at(46, 34), arm2: Limb.at(-38, 36), leg: Limb.at(13, 10), turn: 1), .7, 'Turn your whole chest'),
    (Pose(x: 0, y: 16, lean: 0, arm: Limb.at(-38, 36), arm2: Limb.at(46, 34), leg: Limb.at(13, 10), turn: -1), .7, 'And to the other side'),
  ], front: true),
  'sidebend': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(4, 2), arm2: Limb.body(14, 18), leg: Limb.at(13, 7)), 1, 'Stand tall'),
    (Pose(x: -2, y: 93, lean: 24, arm: Limb(-14, 2), arm2: Limb.body(14, 18), leg: Limb.at(13, 7)), 1.4, 'Slide the weight down your leg'),
  ], front: true, hold: Hold.db, oneHand: true),
  'sideplank': const Move([
    (Pose(x: -6, y: 32, lean: 75, arm: Limb(0, 90), arm2: Limb(176, 0), leg: Limb(-78, 0), leg2: Limb(71, 0)), 1.6, 'Hips high'),
    (Pose(x: -6, y: 34, lean: 76, arm: Limb(0, 90), arm2: Limb(180, 0), leg: Limb(-77, 0), leg2: Limb(70, 0)), 1.6, 'Breathe and hold'),
  ], front: true),
  'hangingraise': const Move([
    (Pose(x: 0, y: 70, lean: 0, arm: Limb.at(5, 172), leg: Limb(2, 4), foot: 50), 1.6, 'Lower without swinging'),
    (Pose(x: -10, y: 72, lean: -12, arch: 4, arm: Limb.at(5, 172), leg: Limb(100, 6), foot: 10), 1.1, 'Lift your legs'),
    (Pose(x: -10, y: 72, lean: -12, arch: 4, arm: Limb.at(5, 172), leg: Limb(100, 6), foot: 10), .3, 'Pause'),
  ], props: [Prop.bar(5, 173)], floor: false),
  'hangingknee': const Move([
    (Pose(x: 0, y: 70, lean: 0, arm: Limb.at(5, 172), leg: Limb(2, 4), foot: 50), 1.5, 'Lower without swinging'),
    (Pose(x: -8, y: 72, lean: -10, arch: 5, arm: Limb.at(5, 172), leg: Limb(124, 116), foot: 30), 1, 'Bring your knees to your chest'),
    (Pose(x: -8, y: 72, lean: -10, arch: 5, arm: Limb.at(5, 172), leg: Limb(124, 116), foot: 30), .3, 'Pause'),
  ], props: [Prop.bar(5, 173)], floor: false),
  'rollout': const Move([
    (Pose(x: -10, y: 50, lean: 62, arch: 4, arm: Limb.at(36, 12), leg: Limb(-2, 88), foot: 172), 1.3, 'Pull back with your core'),
    (Pose(x: 16, y: 34, lean: 84, arch: 3, arm: Limb.at(112, 12), leg: Limb(-50, 40), foot: 172), 1.8, 'Roll out, ribs tucked'),
  ], hold: Hold.plate),
  'cablecrunch': const Move([
    (Pose(x: -10, y: 50, lean: 22, arm: Limb.body(9, 18), leg: Limb(0, 90), foot: 172), 1.4, 'Rise slowly'),
    (Pose(x: -14, y: 50, lean: 78, arch: 11, head: 20, arm: Limb.body(9, 18), leg: Limb(6, 96), foot: 172), 1, 'Curl your ribs to your hips'),
    (Pose(x: -14, y: 50, lean: 78, arch: 11, head: 20, arm: Limb.body(9, 18), leg: Limb(6, 96), foot: 172), .4, 'Breathe out'),
  ], hold: Hold.rope, props: [Prop.cable(46, 176)]),
  'slam': const Move([
    (Pose(x: 2, y: 95, lean: -4, arm: Limb(172, 4), leg: Limb.at(0, 11), foot: 24), .8, 'Reach overhead'),
    (Pose(x: -24, y: 70, lean: 60, arch: 5, arm: Limb(24, 4)), .35, 'Slam it down hard'),
    (Pose(x: -28, y: 56, lean: 62, arm: Limb(14, 4)), .5, 'Pick it up'),
  ], hold: Hold.ball),

  // Whole body and cardio
  'jacks': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(8, 4), leg: Limb.at(5, 7)), .35, 'Feet together'),
    (Pose(y: 88, lean: 0, arm: Limb(156, 10), leg: Limb.at(34, 7)), .35, 'Jump wide'),
  ], front: true),
  'run': const Move([
    (Pose(x: 0, y: 100, lean: 8, arm: Limb(-46, 88), arm2: Limb(36, 92), leg: Limb(62, 70), leg2: Limb(-28, 22), foot: 4, foot2: 50), .26, 'Tall posture'),
    (Pose(x: 0, y: 99, lean: 8, arm: Limb(-8, 88), arm2: Limb(-8, 92), leg: Limb(16, 14), leg2: Limb(-2, 100), foot2: 70), .18, 'Land under your hips'),
    (Pose(x: 0, y: 100, lean: 8, arm: Limb(36, 92), arm2: Limb(-46, 88), leg: Limb(-28, 22), leg2: Limb(62, 70), foot: 50, foot2: 4), .26, 'Relax your shoulders'),
    (Pose(x: 0, y: 99, lean: 8, arm: Limb(-8, 92), arm2: Limb(-8, 88), leg: Limb(-2, 100), leg2: Limb(16, 14), foot: 70), .18, 'Quick, light steps'),
  ]),
  'walk': const Move([
    (Pose(x: 0, y: 93.5, lean: 3, arm: Limb(-22, 14), arm2: Limb(24, 20), leg: Limb(24, 4), leg2: Limb(-22, 12), foot: -14, foot2: 30), .45, 'Heel first'),
    (Pose(x: 0, y: 95, lean: 3, arm: Limb(2, 16), arm2: Limb(2, 16), leg: Limb(0, 2), leg2: Limb(14, 48), foot2: 30), .3, 'Roll through your foot'),
    (Pose(x: 0, y: 93.5, lean: 3, arm: Limb(24, 20), arm2: Limb(-22, 14), leg: Limb(-22, 12), leg2: Limb(24, 4), foot: 30, foot2: -14), .45, 'Swing your arms'),
    (Pose(x: 0, y: 95, lean: 3, arm: Limb(2, 16), arm2: Limb(2, 16), leg: Limb(14, 48), leg2: Limb(0, 2), foot: 30), .3, 'Stand tall'),
  ]),
  'rope': const Move([
    (Pose(y: 91, lean: 1, arm: Limb(-14, 62), leg: Limb.at(0, 7), foot: 8), .24, 'Bounce on your toes'),
    (Pose(y: 101, lean: 1, arm: Limb(-18, 66), leg: Limb.at(1, 16), foot: 34), .24, 'Turn from your wrists'),
  ]),
  'rower': const Move([
    (Pose(x: -18, y: 26, lean: 26, arm: Limb.body(54, -8), leg: Limb.at(30, 18), foot: -34), 1.2, 'Slide forward'),
    (Pose(x: -46, y: 26, lean: 4, arm: Limb.body(54, -12), leg: Limb.at(30, 18), foot: -34), .6, 'Push with your legs'),
    (Pose(x: -50, y: 26, lean: -22, arm: Limb.body(15, -18), leg: Limb.at(30, 18), foot: -34), .4, 'Lean back and pull'),
  ], hold: Hold.rope, props: [Prop.cable(72, 46), Prop.pad(-78, 12, 60, 12)]),
  'bike': const Move([
    (Pose(x: -20, y: 84, lean: 36, head: -18, arm: Limb.at(40, 94), leg: Limb.at(8, 48), leg2: Limb.at(8, 16), foot: 10), .24, 'Smooth circles'),
    (Pose(x: -20, y: 84, lean: 36, head: -18, arm: Limb.at(40, 94), leg: Limb.at(24, 32), leg2: Limb.at(-8, 32), foot: 6), .24, 'Push through'),
    (Pose(x: -20, y: 84, lean: 36, head: -18, arm: Limb.at(40, 94), leg: Limb.at(8, 16), leg2: Limb.at(8, 48), foot: 14), .24, 'Smooth circles'),
    (Pose(x: -20, y: 84, lean: 36, head: -18, arm: Limb.at(40, 94), leg: Limb.at(-8, 32), leg2: Limb.at(24, 32), foot: 20), .24, 'Relax your grip'),
  ], props: [Prop.pad(-32, 73, -10, 73), Prop.pad(-20, 70, -6, 8), Prop.pad(42, 92, 48, 8), Prop.pad(-20, 6, 58, 6)]),

  // Stretches
  'toetouch': const Move([
    (Pose(y: 93, lean: 0, arm: Limb(4, 4)), 1.6, 'Roll back up slowly'),
    (Pose(x: -14, y: 92, lean: 128, arch: 6, head: 18, arm: Limb(2, 2)), 2, 'Fold from your hips'),
    (Pose(x: -14, y: 92, lean: 132, arch: 7, head: 20, arm: Limb(2, 2)), 1.6, 'Breathe and relax'),
  ]),
  'quadstretch': const Move([
    (Pose(x: 0, y: 93, lean: 2, arm: Limb.at(-18, 74, 1), arm2: Limb.at(44, 120), leg: Limb(-4, 138), leg2: Limb.at(0, 7), foot: 70, foot2: 0), 2, 'Heel towards your glute'),
    (Pose(x: 2, y: 93, lean: 0, arm: Limb.at(-22, 78, 1), arm2: Limb.at(44, 120), leg: Limb(-12, 138), leg2: Limb.at(0, 7), foot: 70, foot2: 0), 2, 'Knees together, hips forward'),
  ], props: [Prop.pad(48, 4, 48, 150)]),
  'hipflexor': const Move([
    (Pose(x: -10, y: 50, lean: 0, arm: Limb.at(22, 58), leg: Limb.at(30, 7), leg2: Limb(-10, 78), foot2: 172), 2, 'Tuck your hips under'),
    (Pose(x: 4, y: 45, lean: -2, arm: Limb.at(28, 56), leg: Limb.at(30, 7), leg2: Limb(-28, 60), foot2: 172), 2, 'Shift forward and breathe'),
  ]),
  'childpose': const Move([
    (Pose(x: -10, y: 50, lean: 80, arm: Limb(6, 2), leg: Limb(4, 92), foot: 172), 1.8, 'Rise up'),
    (Pose(x: -34, y: 27, lean: 100, arch: 6, head: 6, arm: Limb(84, 4), leg: Limb(62, 150), foot: 172), 2, 'Sit back onto your heels'),
    (Pose(x: -35, y: 26, lean: 102, arch: 7, head: 8, arm: Limb(84, 4), leg: Limb(63, 151), foot: 172), 1.8, 'Reach long and breathe'),
  ]),
  'catcow': const Move([
    (Pose(x: -14, y: 50, lean: 78, arch: 13, head: 34, arm: Limb(0, 2), leg: Limb(4, 92), foot: 172), 1.8, 'Round your back'),
    (Pose(x: -14, y: 50, lean: 78, arch: -9, head: -34, arm: Limb(0, 2), leg: Limb(4, 92), foot: 172), 1.8, 'Drop your belly and look up'),
  ]),
  'seatedfold': const Move([
    (Pose(x: -30, y: 11, lean: 2, arm: Limb(40, 10), leg: Limb.at(54, 8), foot: -80), 1.8, 'Sit tall'),
    (Pose(x: -30, y: 11, lean: 56, arch: 6, head: 6, arm: Limb.at(50, 18), leg: Limb.at(54, 8), foot: -80), 2, 'Reach for your toes'),
    (Pose(x: -30, y: 11, lean: 60, arch: 7, head: 8, arm: Limb.at(53, 18), leg: Limb.at(54, 8), foot: -80), 1.6, 'Breathe out and ease further'),
  ]),
  'calfstretch': const Move([
    (Pose(x: 0, y: 86, lean: 16, arm: Limb.at(48, 124), leg: Limb.at(22, 7), leg2: Limb.at(-32, 7)), 1.8, 'Hands on the wall'),
    (Pose(x: 8, y: 80, lean: 18, arm: Limb.at(48, 122), leg: Limb.at(22, 7), leg2: Limb.at(-32, 7)), 2, 'Press your back heel down'),
  ], props: [Prop.wall(51)]),
  'kneetochest': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb(88, 0), leg: Limb.at(40, 7), leg2: Limb.at(40, 7)), 1.5, 'Lie flat'),
    (Pose(x: 0, y: 11, lean: -90, head: 6, arm: Limb.at(-14, 50), leg: Limb.at(16, 49), leg2: Limb.at(40, 7), foot: -10), 1.8, 'Pull one knee in'),
    (Pose(x: 0, y: 11, lean: -90, head: 6, arm: Limb.at(-18, 48), leg: Limb.at(12, 50), leg2: Limb.at(40, 7), foot: -10), 1.6, 'Breathe and hold'),
  ]),
  'hamstringlying': const Move([
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.at(8, 46), leg: Limb(150, 40), leg2: Limb.at(84, 8), foot: -40, foot2: -70), 1.8, 'Hold behind your thigh'),
    (Pose(x: 0, y: 11, lean: -90, arm: Limb.at(-2, 50), leg: Limb(182, 4), leg2: Limb.at(84, 8), foot: -80, foot2: -70), 2, 'Straighten your knee'),
  ]),
  'sidestretch': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(168, 4), arm2: Limb.body(6, -44), leg: Limb.at(13, 7)), 1.8, 'Reach tall'),
    (Pose(x: 3, y: 93.2, lean: -24, arm: Limb(196, 6), arm2: Limb.body(4, -46), leg: Limb.at(13, 7)), 2, 'Lean over and breathe'),
  ], front: true),
  'tricepstretch': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb(160, 120), arm2: Limb.at(-26, 176), leg: Limb.at(13, 7)), 2, 'Hand down your back'),
    (Pose(y: 93.2, lean: -4, arm: Limb(172, 130), arm2: Limb.at(-20, 178), leg: Limb.at(13, 7)), 2, 'Ease the elbow across'),
  ], front: true),
  'reachup': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(5, 180), leg: Limb.at(13, 7)), 1.8, 'Link your hands'),
    (Pose(y: 94, lean: 0, arm: Limb.at(4, 198), leg: Limb.at(13, 7)), 2, 'Push your palms up'),
  ], front: true),
  'chestopen': const Move([
    (Pose(y: 93.6, lean: 0, arm: Limb.at(6, 129, 3), leg: Limb.at(13, 7)), 1.2, 'Hands together in front'),
    (Pose(y: 93.6, lean: 0, arm: Limb(98, 0), leg: Limb.at(13, 7)), 1.2, 'Open wide'),
    (Pose(y: 93.6, lean: 0, arm: Limb(102, 0), leg: Limb.at(13, 7)), .8, 'Lift your chest'),
  ], front: true),
  'legswing': const Move([
    (Pose(x: 0, y: 93, lean: 2, arm: Limb.at(46, 112), leg: Limb(58, 6), leg2: Limb.at(0, 7), foot: -40, foot2: 0), .7, 'Swing forward'),
    (Pose(x: 0, y: 93, lean: 10, arm: Limb.at(46, 112), leg: Limb(-34, 10), leg2: Limb.at(0, 7), foot: 30, foot2: 0), .7, 'And back'),
  ], props: [Prop.pad(48, 4, 48, 130)]),
  'hipcircle': const Move([
    (Pose(x: 8, y: 92, lean: -5, arm: Limb.body(8, -42), leg: Limb.at(15, 7)), .6, 'Draw big circles'),
    (Pose(x: 0, y: 93, lean: 0, arm: Limb.body(8, -42), leg: Limb.at(15, 7)), .6, 'Shoulders still'),
    (Pose(x: -8, y: 92, lean: 5, arm: Limb.body(8, -42), leg: Limb.at(15, 7)), .6, 'Draw big circles'),
    (Pose(x: 0, y: 91, lean: 0, arm: Limb.body(8, -42), leg: Limb.at(15, 7)), .6, 'Then change direction'),
  ], front: true),

  // Neck
  'necknod': const Move([
    (Pose(y: 93, lean: 0, head: 2), 1.4, 'Look straight ahead'),
    (Pose(y: 93, lean: 0, head: 46), 1.6, 'Chin towards your chest'),
    (Pose(y: 93, lean: 0, head: 48), 1.2, 'Breathe and hold'),
  ]),
  'necktilt': const Move([
    (Pose(y: 93.6, lean: 0, head: 30, leg: Limb.at(13, 7)), 1.6, 'Ear towards your shoulder'),
    (Pose(y: 93.6, lean: 0, head: 32, leg: Limb.at(13, 7)), .8, 'Hold'),
    (Pose(y: 93.6, lean: 0, head: -30, leg: Limb.at(13, 7)), 1.6, 'Now the other side'),
    (Pose(y: 93.6, lean: 0, head: -32, leg: Limb.at(13, 7)), .8, 'Hold'),
  ], front: true),
  'neckpress': const Move([
    (Pose(y: 93, lean: 0, head: 0, arm: Limb.body(13, 24), arm2: Limb.body(13, 24)), 1.6, 'Push your forehead into your hands'),
    (Pose(y: 93, lean: 0, head: 5, arm: Limb.body(13, 23), arm2: Limb.body(13, 23)), 1.6, 'Let nothing move'),
  ]),
  'neckcurl': const Move([
    (Pose(x: 0, y: 51, lean: -90, head: -34, arm: Limb.body(13, 22), leg: Limb.at(34, 7)), 1.6, 'Lower slowly'),
    (Pose(x: 0, y: 51, lean: -90, head: 30, arm: Limb.body(22, 18), leg: Limb.at(34, 7)), 1.2, 'Curl your chin to your chest'),
  ], hold: Hold.plate, props: [Prop.bench(-54, 10, 41)]),
};

