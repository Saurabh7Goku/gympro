import '../core/dates.dart';
import '../core/doc_store.dart';
import '../logic/membership.dart';

enum Role {
  owner('Gym owner'), trainer('Trainer'), member('Member');

  const Role(this.label);
  final String label;
  static Role of(String? s) => values.firstWhere((r) => r.name == s, orElse: () => member);
}

class Gym {
  Gym(this.id, this.data);
  final String id;
  final Json data;
  String get name => data.str('name', 'My gym');
  String get code => data.str('code');
  String get ownerUid => data.str('ownerUid');
  String get phone => data.str('phone');
  String get address => data.str('address');
  String get hours => data.str('hours');
  String get upiId => data.str('upiId');
}

class Member {
  Member(this.id, this.data);
  final String id;
  final Json data;
  String get name => data.str('name', 'Member');
  String get phone => data.str('phone');
  String? get uid => data.strOrNull('uid');
  String get planName => data.str('planName');
  String? get planId => data.strOrNull('planId');
  String? get startsOn => data.strOrNull('startsOn');
  String? get endsOn => data.strOrNull('endsOn');
  String get joinedOn => data.str('joinedOn');
  num get due => data['due'] is num ? data['due'] as num : 0;
  bool get frozen => data.flag('frozen');
  String? get programId => data.strOrNull('programId');
  String? get dietId => data.strOrNull('dietId');
  String? get trainerUid => data.strOrNull('trainerUid');
  String get notes => data.str('notes');
  /// Where a renewal continues from. On hold, the saved days count from today.
  String? endsOnFrom(DateTime now) => frozen && endsOn != null ? dayKey(addDays(now, data.whole('daysLeft'))) : endsOn;
  Standing standing([DateTime? now]) => standingOf(endsOn: endsOn, frozen: frozen, now: now);
}

class MembershipPlan {
  MembershipPlan(this.id, this.data);
  final String id;
  final Json data;
  String get name => data.str('name');
  int get months => data.whole('months', 1);
  num get price => data['price'] is num ? data['price'] as num : 0;
}

class Payment {
  Payment(this.id, this.data);
  final String id;
  final Json data;
  String get memberId => data.str('memberId');
  String get memberName => data.str('memberName');
  num get amount => data['amount'] is num ? data['amount'] as num : 0;
  String get method => data.str('method', 'Cash');
  String get date => data.str('date');
  String get note => data.str('note');
  String get ref => data.str('ref');
  /// Members report a UPI payment as `submitted`; only the owner confirms it.
  bool get confirmed => data.str('status') == 'confirmed';
}

class ProgramItem {
  const ProgramItem({required this.exerciseId, this.sets = 3, this.reps = '10', this.rest = 90});
  factory ProgramItem.from(Json j) =>
      ProgramItem(exerciseId: j.str('ex'), sets: j.whole('sets', 3), reps: j.str('reps', '10'), rest: j.whole('rest', 90));
  final String exerciseId, reps;
  final int sets, rest;
  Json toJson() => {'ex': exerciseId, 'sets': sets, 'reps': reps, 'rest': rest};
}

class ProgramDay {
  const ProgramDay({required this.name, required this.items});
  factory ProgramDay.from(Json j) => ProgramDay(name: j.str('name'), items: [for (final i in j.maps('items')) ProgramItem.from(i)]);
  final String name;
  final List<ProgramItem> items;
  Json toJson() => {'name': name, 'items': [for (final i in items) i.toJson()]};
  /// Working time plus rest, rounded to five minutes.
  int get minutes {
    final s = items.fold<int>(300, (a, i) => a + i.sets * (45 + i.rest));
    return (s / 300).round() * 5;
  }
}

class Program {
  const Program({required this.id, required this.name, this.about = '', this.level = 'Beginner', required this.days, this.builtIn = false});
  factory Program.from(String id, Json j) => Program(
      id: id, name: j.str('name'), about: j.str('about'), level: j.str('level', 'Beginner'),
      days: [for (final d in j.maps('days')) ProgramDay.from(d)]);
  final String id, name, about, level;
  final List<ProgramDay> days;
  final bool builtIn;
  Json toJson() => {'name': name, 'about': about, 'level': level, 'days': [for (final d in days) d.toJson()]};
}

class DietPlan {
  DietPlan(this.id, this.data);
  final String id;
  final Json data;
  String get name => data.str('name');
  int get kcal => data.whole('kcal');
  int get protein => data.whole('protein');
  String get about => data.str('about');
  /// Each meal has `name`, `time` and `items` (free text).
  List<Json> get meals => data.maps('meals');
}

class LoggedSet {
  const LoggedSet({this.kg = 0, this.reps = 0, this.seconds = 0, this.done = false});
  factory LoggedSet.from(Json j) => LoggedSet(kg: j.real('kg'), reps: j.whole('reps'), seconds: j.whole('sec'), done: j.flag('done'));
  final double kg;
  final int reps, seconds;
  final bool done;
  double get volume => done ? kg * reps : 0;
  LoggedSet copyWith({double? kg, int? reps, int? seconds, bool? done}) =>
      LoggedSet(kg: kg ?? this.kg, reps: reps ?? this.reps, seconds: seconds ?? this.seconds, done: done ?? this.done);
  Json toJson() => {'kg': kg, 'reps': reps, if (seconds > 0) 'sec': seconds, 'done': done};
}

class LoggedExercise {
  const LoggedExercise({required this.exerciseId, required this.name, required this.group, required this.sets, this.rest = 90, this.target = ''});
  factory LoggedExercise.from(Json j) => LoggedExercise(
      exerciseId: j.str('ex'), name: j.str('name'), group: j.str('g'), rest: j.whole('rest', 90), target: j.str('target'),
      sets: [for (final s in j.maps('sets')) LoggedSet.from(s)]);
  final String exerciseId, name, group, target;
  final int rest;
  final List<LoggedSet> sets;
  LoggedExercise withSets(List<LoggedSet> s) =>
      LoggedExercise(exerciseId: exerciseId, name: name, group: group, sets: s, rest: rest, target: target);
  Json toJson() => {'ex': exerciseId, 'name': name, 'g': group, 'rest': rest, 'target': target, 'sets': [for (final s in sets) s.toJson()]};
}

class Workout {
  const Workout({required this.id, required this.name, required this.startedAt, this.minutes = 0, this.items = const [], this.kind = 'strength', this.km = 0, this.records = const []});
  factory Workout.from(String id, Json j) => Workout(
      id: id, name: j.str('name'), startedAt: j.time('startedAt') ?? DateTime(2000), minutes: j.whole('minutes'), kind: j.str('kind', 'strength'),
      km: j.real('km'), records: j.strings('records'), items: [for (final i in j.maps('items')) LoggedExercise.from(i)]);
  final String id, name, kind;
  final DateTime startedAt;
  final int minutes;
  final double km;
  final List<LoggedExercise> items;
  /// Names of exercises where this session set a new best.
  final List<String> records;
  double get volume => items.fold(0, (a, e) => a + e.sets.fold(0.0, (b, s) => b + s.volume));
  int get doneSets => items.fold(0, (a, e) => a + e.sets.where((s) => s.done).length);
  int get totalSets => items.fold(0, (a, e) => a + e.sets.length);
}

class FoodEntry {
  FoodEntry(this.id, this.data);
  final String id;
  final Json data;
  String get name => data.str('name');
  String get serving => data.str('serving');
  String get meal => data.str('meal', 'Snacks');
  String get date => data.str('date');
  double get qty => data.real('qty', 1);
  double get kcal => data.real('kcal') * qty;
  double get protein => data.real('p') * qty;
  double get carbs => data.real('c') * qty;
  double get fat => data.real('f') * qty;
}
