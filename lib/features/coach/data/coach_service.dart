import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../../core/config/ai_config.dart';

import 'package:flutter/services.dart';

import '../../profile/domain/user_profile.dart';
import 'coach_repository.dart';

class CoachService {
  CoachService(this._repository);
  final CoachRepository _repository;

  Stream<String> reply({
    required String uid,
    required UserProfile profile,
    required String question,
  }) async* {
    if (!profile.aiProcessingConsent)
      throw StateError(
        'Enable AI processing consent in Settings before using the coach.',
      );
    if (question.trim().isEmpty || question.trim().length > 3000)
      throw ArgumentError('Enter a message of 1–3000 characters.');

    final history = await _repository.recentMessages(uid);
    await _repository.addMessage(uid, 'user', question);
    final systemPrompt = await rootBundle.loadString(
      'assets/prompts/coach_system.v1.txt',
    );
    final model = FirebaseAI.googleAI().generativeModel(
      model: AiConfig.model,
      systemInstruction: Content.system(systemPrompt),
      generationConfig: GenerationConfig(
        temperature: 0.55,
        maxOutputTokens: 1200,
      ),
    );
    final profileContext = {
      'goal': profile.goal,
      'experience': profile.experience,
      'trainingMonths': profile.trainingMonths,
      'trainingDaysPerWeek': profile.trainingDays,
      'preferredWeekdaysMondayFirst': profile.preferredWeekdays,
      'sessionMinutes': profile.sessionMinutes,
      'availableEquipment': profile.equipment,
      'cardioPreferences': profile.cardioPreferences,
      'priorityMuscles': profile.priorityMuscles,
      'age': profile.age,
      'readinessFlag': profile.readinessFlag,
      'limitationsReportedByUser': profile.limitations,
    };
    final transcript = [
      for (final message in history)
        {'role': message.role, 'text': message.text},
      {'role': 'user', 'text': question.trim()},
    ];
    final prompt =
        'Answer the latest user message. Use this profile and recent conversation as context only. Do not execute or claim changes to account data. If a change is useful, direct the user to the matching screen so they can review it themselves.\nPROFILE_JSON=${jsonEncode(profileContext)}\nRECENT_MESSAGES_JSON=${jsonEncode(transcript)}';
    final buffer = StringBuffer();
    await for (final chunk in model.generateContentStream([
      Content.text(prompt),
    ])) {
      final text = chunk.text;
      if (text == null || text.isEmpty) continue;
      buffer.write(text);
      yield text;
    }
    final answer = buffer.toString().trim();
    if (answer.isEmpty)
      throw StateError('The coach returned an empty response.');
    await _repository.addMessage(uid, 'assistant', answer);
  }
}
