import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/doc_store.dart';

const bodyParts = <String, String>{
  'chest': 'Chest', 'back': 'Back', 'shoulders': 'Shoulders', 'biceps': 'Biceps', 'triceps': 'Triceps', 'forearms': 'Forearms',
  'core': 'Core', 'glutes': 'Glutes', 'quads': 'Quads', 'hamstrings': 'Hamstrings', 'calves': 'Calves', 'hips': 'Hips', 'neck': 'Neck',
};

class Exercise {
  Exercise._(Json j)
      : id = j.str('id'), name = j.str('n'), group = j.str('g'), primary = j.strings('p'), secondary = j.strings('s'),
        equipment = j.str('eq'), level = j.str('l'), category = j.str('c'), family = j.str('f'), steps = j.strings('st'),
        timed = j.whole('t') == 1, clip = j['v'] is int ? j['v'] as int : null, move = j.str('m'),
        photo = j.whole('x') == 1 ? null : 'assets/photos/${j.str('id')}.webp';

  final String id, name, group, equipment, level, category, family;
  final List<String> primary, secondary, steps;

  /// Measured in seconds rather than reps, such as planks and stretches.
  final bool timed;

  /// Bundled video number, when an openly licensed clip exists.
  final int? clip;


  /// Which animated movement to draw, in the form [moveFor] reads.
  final String move;

  /// One still used in lists. Null means the list shows the animated figure.
  final String? photo;
  String? get clipAsset => clip == null ? null : 'assets/clips/$clip.mp4';
  bool get stretch => category == 'stretching' || family == 'roll';
  bool get bodyweight => equipment == 'Bodyweight';

  late final String _haystack = '$name ${bodyParts[group]} ${primary.join(' ')} $equipment'.toLowerCase().replaceAll('-', ' ');
  bool matches(String query) =>
      query.toLowerCase().replaceAll('-', ' ').split(RegExp(r'\s+')).every(_haystack.contains);
}

class ExerciseLibrary {
  ExerciseLibrary(this.all) : byId = {for (final e in all) e.id: e};
  factory ExerciseLibrary.parse(String source) => ExerciseLibrary([
        for (final e in (jsonDecode(source) as Map)['exercises'] as List) Exercise._(Json.from(e as Map)),
      ]);
  static Future<ExerciseLibrary> load() async =>
      ExerciseLibrary.parse(await rootBundle.loadString('assets/exercises/library.json'));

  final List<Exercise> all;
  final Map<String, Exercise> byId;
  late final List<String> equipment = {for (final e in all) e.equipment}.toList()..sort();

  List<Exercise> find({String query = '', String? group, String? equipment, String? level, bool clipsOnly = false, bool? stretches}) {
    final q = query.trim();
    return [
      for (final e in all)
        if ((group == null || e.group == group) &&
            (equipment == null || e.equipment == equipment) &&
            (level == null || e.level == level) &&
            (!clipsOnly || e.clip != null) &&
            (stretches == null || e.stretch == stretches) &&
            (q.isEmpty || e.matches(q)))
          e,
    ];
  }
}
