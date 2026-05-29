import 'dart:convert';
import 'package:http/http.dart' as http;

Future<List<dynamic>> getAdaptedTest(String userId, String category) async {
  final url = Uri.parse(
    'http://10.0.2.2:3000/generate-test/$userId/$category',
  ); // Android emulator: folosește 10.0.2.2 în loc de localhost

  final response = await http.get(url);

  if (response.statusCode == 200) {
    final data = json.decode(response.body);
    return data['questions']; // Listă de întrebări
  } else {
    throw Exception('Failed to load adapted test');
  }
}
