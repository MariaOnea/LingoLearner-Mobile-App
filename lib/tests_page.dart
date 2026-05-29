import 'package:flutter/material.dart';
import 'package:licenta/test_intro_page.dart';
import 'services/test_service.dart'; // asigură-te că ai importul corect

class TestsPage extends StatefulWidget {
  @override
  _TestsPageState createState() => _TestsPageState();
}

class _TestsPageState extends State<TestsPage> {
  List<dynamic> questions = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadTest();
  }

  Future<void> loadTest() async {
    try {
      final result = await getAdaptedTest('abc123', 'colors');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TestIntroPage(category: 'colors', questions: result),
        ),
      );
    } catch (e) {
      print('❌ Eroare la încărcare test: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: Text('Test Personalizat')),
      body: ListView.builder(
        itemCount: questions.length,
        itemBuilder: (context, index) {
          final q = questions[index];
          return ListTile(
            title: Text('Întrebare: ${q['activityId']}'),
            subtitle: Text('Dificultate: ${q['difficulty']}'),
          );
        },
      ),
    );
  }
}
