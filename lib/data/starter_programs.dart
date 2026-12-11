import '../models/models.dart';

ProgramItem _i(String ex, int sets, String reps, [int rest = 90]) =>
    ProgramItem(exerciseId: ex, sets: sets, reps: reps, rest: rest);

/// Programs every member gets, even before the gym writes its own.
final starterPrograms = <Program>[
  Program(id: 'starter-full', name: 'First 8 weeks', level: 'Beginner', builtIn: true,
    about: 'Three full-body days a week. Learn the main lifts and add a little weight when every rep feels solid.',
    days: [
      ProgramDay(name: 'Full body A', items: [
        _i('Goblet_Squat', 3, '10'), _i('Dumbbell_Bench_Press', 3, '10'), _i('Seated_Cable_Rows', 3, '12'),
        _i('Side_Lateral_Raise', 2, '15', 60), _i('Plank', 3, '30', 45),
      ]),
      ProgramDay(name: 'Full body B', items: [
        _i('Romanian_Deadlift', 3, '10'), _i('Dumbbell_Shoulder_Press', 3, '10'), _i('Wide-Grip_Lat_Pulldown', 3, '12'),
        _i('Dumbbell_Bicep_Curl', 2, '12', 60), _i('Triceps_Pushdown', 2, '12', 60),
      ]),
      ProgramDay(name: 'Full body C', items: [
        _i('Leg_Press', 3, '12'), _i('Pushups', 3, '10'), _i('One-Arm_Dumbbell_Row', 3, '10'),
        _i('Lying_Leg_Curls', 3, '12', 60), _i('Crunches', 3, '15', 45),
      ]),
    ]),
  Program(id: 'starter-home', name: 'Home, no equipment', level: 'Beginner', builtIn: true,
    about: 'Three short sessions using only your body weight. Good for travel days and missed gym days.',
    days: [
      ProgramDay(name: 'Push and legs', items: [
        _i('Bodyweight_Squat', 4, '15', 60), _i('Pushups', 4, '10', 60), _i('Bench_Dips', 3, '12', 60), _i('Plank', 3, '30', 45),
      ]),
      ProgramDay(name: 'Glutes and core', items: [
        _i('Bodyweight_Walking_Lunge', 3, '12', 60), _i('Butt_Lift_Bridge', 4, '15', 45), _i('Mountain_Climbers', 3, '20', 45),
        _i('Russian_Twist', 3, '20', 45),
      ]),
      ProgramDay(name: 'Whole body', items: [
        _i('Bodyweight_Squat', 3, '20', 45), _i('Incline_Push-Up', 3, '12', 45), _i('Superman', 3, '12', 45), _i('Crunches', 3, '20', 45),
      ]),
    ]),
  Program(id: 'starter-upperlower', name: 'Upper and lower split', level: 'Intermediate', builtIn: true,
    about: 'Four days a week. Each muscle is trained twice, with heavier and lighter days.',
    days: [
      ProgramDay(name: 'Upper, heavy', items: [
        _i('Barbell_Bench_Press_-_Medium_Grip', 4, '6', 150), _i('Bent_Over_Barbell_Row', 4, '6', 150),
        _i('Standing_Military_Press', 3, '8', 120), _i('Pullups', 3, '8', 120), _i('Barbell_Curl', 3, '10', 60),
      ]),
      ProgramDay(name: 'Lower, heavy', items: [
        _i('Barbell_Squat', 4, '6', 180), _i('Romanian_Deadlift', 3, '8', 150), _i('Leg_Press', 3, '10', 120),
        _i('Standing_Calf_Raises', 4, '12', 60),
      ]),
      ProgramDay(name: 'Upper, light', items: [
        _i('Incline_Dumbbell_Press', 3, '10'), _i('Wide-Grip_Lat_Pulldown', 3, '12'), _i('Side_Lateral_Raise', 4, '15', 60),
        _i('Face_Pull', 3, '15', 60), _i('Triceps_Pushdown_-_Rope_Attachment', 3, '12', 60), _i('Hammer_Curls', 3, '12', 60),
      ]),
      ProgramDay(name: 'Lower, light', items: [
        _i('Barbell_Hip_Thrust', 3, '10', 120), _i('Dumbbell_Lunges', 3, '10'), _i('Leg_Extensions', 3, '15', 60),
        _i('Lying_Leg_Curls', 3, '12', 60), _i('Hanging_Leg_Raise', 3, '12', 60),
      ]),
    ]),
  Program(id: 'starter-ppl', name: 'Push, pull, legs', level: 'Intermediate', builtIn: true,
    about: 'Run it three days a week, or twice through for six. Built for adding muscle.',
    days: [
      ProgramDay(name: 'Push', items: [
        _i('Barbell_Bench_Press_-_Medium_Grip', 4, '8', 120), _i('Incline_Dumbbell_Press', 3, '10'),
        _i('Dumbbell_Shoulder_Press', 3, '10'), _i('Side_Lateral_Raise', 4, '15', 60), _i('Triceps_Pushdown', 3, '12', 60),
      ]),
      ProgramDay(name: 'Pull', items: [
        _i('Barbell_Deadlift', 3, '5', 180), _i('Wide-Grip_Lat_Pulldown', 3, '10'), _i('Seated_Cable_Rows', 3, '12'),
        _i('Face_Pull', 3, '15', 60), _i('Barbell_Curl', 3, '10', 60),
      ]),
      ProgramDay(name: 'Legs', items: [
        _i('Barbell_Squat', 4, '8', 150), _i('Romanian_Deadlift', 3, '10', 120), _i('Leg_Extensions', 3, '15', 60),
        _i('Lying_Leg_Curls', 3, '12', 60), _i('Standing_Calf_Raises', 4, '15', 60),
      ]),
    ]),
  Program(id: 'starter-fatloss', name: 'Short rest circuits', level: 'Beginner', builtIn: true,
    about: 'Three brisk full-body days with 45-second rests. Pair it with a small calorie deficit and daily walking.',
    days: [
      ProgramDay(name: 'Circuit A', items: [
        _i('Goblet_Squat', 3, '15', 45), _i('Pushups', 3, '12', 45), _i('One-Arm_Dumbbell_Row', 3, '12', 45), _i('Mountain_Climbers', 3, '30', 45),
      ]),
      ProgramDay(name: 'Circuit B', items: [
        _i('Dumbbell_Lunges', 3, '12', 45), _i('Dumbbell_Shoulder_Press', 3, '12', 45), _i('Wide-Grip_Lat_Pulldown', 3, '15', 45), _i('Plank', 3, '40', 45),
      ]),
      ProgramDay(name: 'Circuit C', items: [
        _i('Leg_Press', 3, '15', 45), _i('Dumbbell_Bench_Press', 3, '12', 45), _i('Seated_Cable_Rows', 3, '15', 45), _i('Russian_Twist', 3, '24', 45),
      ]),
    ]),
];
