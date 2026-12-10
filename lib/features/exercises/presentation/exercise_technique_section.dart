import 'package:flutter/material.dart';

import '../domain/exercise_technique_animation.dart';
import 'exercise_animation_player.dart';

class ExerciseTechniqueSection extends StatelessWidget {
  const ExerciseTechniqueSection({super.key, required this.exercise});
  final Map<String, dynamic> exercise;

  @override
  Widget build(BuildContext context) {
    final animation = ExerciseTechniqueAnimation.tryParse(
      exercise['techniqueAnimation'],
    );
    if (animation != null) return ExerciseAnimationPlayer(animation: animation);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('Reviewed animation unavailable'),
        subtitle: const Text(
          'This exercise does not have an approved movement animation yet. Use the written cues below and avoid adding it to an AI plan until an expert-reviewed animation is available.',
        ),
      ),
    );
  }
}
