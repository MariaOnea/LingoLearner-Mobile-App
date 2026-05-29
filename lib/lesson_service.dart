import 'dart:convert';
import 'package:http/http.dart' as http;
import 'lesson_model.dart';

class LessonService {
  static const String baseUrl =
      'http://10.0.2.2:3000'; // pentru emulator Android

  static Future<List<Lesson>> fetchAllLessons() async {
    final response = await http.get(Uri.parse('$baseUrl/lessons'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Lesson>.from(data.map((e) => Lesson.fromJson(e)));
    } else {
      throw Exception('Eroare la încărcarea lecțiilor');
    }
  }
}
