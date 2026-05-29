import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

Future<http.Response?> awardXP(
  String gameType, {
  String? lessonId,
  String? category,
  String? context, // ✅ context este important
}) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('userId');
  if (userId == null) return null;

  final url = Uri.parse('http://10.0.2.2:3000/userstats/add-xp/$userId');

  final body = {
    'gameType': gameType,
    if (lessonId != null) 'lessonId': lessonId,
    if (category != null) 'category': category,
    if (context != null) 'context': context, // ✅ esențial
  };

  try {
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('✅ XP primit: ${data['xp']} | Nivel: ${data['level']}');
    } else if (response.statusCode == 409) {
      print(
        'ℹ️ XP deja acordat pentru acest $context ($lessonId sau $category)',
      );
    } else {
      print('❌ Eroare la acordare XP: ${response.statusCode}');
    }

    return response;
  } catch (e) {
    print('❌ Eroare rețea la acordare XP: $e');
    return null;
  }
}
