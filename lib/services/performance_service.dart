import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> submitLessonPerformance({
  required String lessonId,
  required String activityId,
  required String difficulty,
  required int attempts,
  double timeSpent = 15.0,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('userId');
  if (userId == null) return;

  final score = 1.0 / attempts;
  final chapter = lessonId.replaceAll("lesson_", "");
  final type = activityId.contains("write") ? "write_word" : "image_choice";

  await http.post(
    Uri.parse('http://10.0.2.2:3000/userperformance'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'userId': userId,
      'lessonId': lessonId,
      'activityId': activityId,
      'difficulty': difficulty,
      'attempts': attempts,
      'score': score,
      'timeSpent': timeSpent,
      'completedAt': DateTime.now().toIso8601String(),
      'context': 'lesson',
      'chapter': chapter,
      'type': type,
      'success': true,
    }),
  );
}
