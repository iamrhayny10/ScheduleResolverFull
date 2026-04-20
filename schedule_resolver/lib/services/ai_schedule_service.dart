import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {
  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  // IMPORTANT: Set your Gemini API Key here
  final String _apiKey = '';

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apiKey.isEmpty) {
      _errorMessage = 'API Key is missing. Please add your Gemini API Key.';
      notifyListeners();
      return;
    }

    if (tasks.isEmpty) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final model = GenerativeModel(model: 'models/gemini-2.5-flash', apiKey: _apiKey);
      final tasksJson = jsonEncode(tasks.map((t) => t.toJson()).toList());

      final prompt = '''
        You are an expert student scheduling assistant. The user has provided the following tasks for their day in JSON format: $tasksJson
        
        Your job is to analyze these tasks, identify any overlaps or conflicts in their start and end time and suggest a better balanced schedule.
        Consider their urgency, importance, and required energy level.
        
        Please provide exactly 4 sections of markdown text:
        
        1. ### Detected Conflicts
        List any Scheduling conflicts.
        2. ### Ranked Tasks
        Rank which tasks need attention first based on the urgency, importance, and energy. Provide a brief reason on each.
        3. ### Recommended Schedule
        Provide a revised daily timeline view adjusting the task time.
        4. ### Explanation 
        Explain why this Recommendation was made.
      ''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        _currentAnalysis = _parseResponse(response.text!);
      } else {
        _errorMessage = 'Empty response from AI';
      }
    } catch (e) {
      _errorMessage = 'Failed to analyze schedule: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ScheduleAnalysis _parseResponse(String fullText) {
    String conflicts = "",
        rankedTasks = "",
        recommendedSchedule = "",
        explanation = "";

    final sections = fullText.split('### ');

    for (var section in sections) {
      if (section.startsWith('Detected Conflicts')) {
        conflicts = section.replaceFirst('Detected Conflicts', '').trim();
      } else if (section.startsWith('Ranked Tasks')) {
        rankedTasks = section.replaceFirst('Ranked Tasks', '').trim();
      } else if (section.startsWith('Recommended Schedule')) {
        recommendedSchedule = section.replaceFirst('Recommended Schedule', '').trim();
      } else if (section.startsWith('Explanation')) {
        explanation = section.replaceFirst('Explanation', '').trim();
      }
    }

    return ScheduleAnalysis(
      conflicts: conflicts,
      rankedTasks: rankedTasks,
      recommendedSchedule: recommendedSchedule,
      explanation: explanation,
    );
  }

  void clearAnalysis() {
    _currentAnalysis = null;
    notifyListeners();
  }
}
