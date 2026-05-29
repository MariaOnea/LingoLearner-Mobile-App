import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> submitLessonPerformance({
  required String lessonId,
  required String activityId,
  required String difficulty,
  required int attempts,
  double timeSpent = 15.0,
  String context = 'lesson', // implicit lecție
}) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('userId');

  if (userId == null) {
    print('⚠️ User ID lipsă. Nu putem trimite performanța.');
    return;
  }

  final score = 1.0 / attempts;

  final response = await http.post(
    Uri.parse('http://10.0.2.2:3000/userperformance'),
    headers: {'Content-Type': 'application/json'},
    body: json.encode({
      'userId': userId,
      'lessonId': lessonId,
      'activityId': activityId,
      'difficulty': difficulty,
      'score': score,
      'timeSpent': timeSpent,
      'completedAt': DateTime.now().toIso8601String(),
      'context': context, // poate fi "lesson" sau "test"
    }),
  );

  print(
    '📤 [$context] Trimitere performanță: ${response.statusCode} ${response.body}',
  );
}
