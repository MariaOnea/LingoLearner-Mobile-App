import 'package:flutter/material.dart';
import 'test_question_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TestIntroPage extends StatefulWidget {
  final String category;
  final List<dynamic> questions;

  const TestIntroPage({
    super.key,
    required this.category,
    required this.questions,
  });

  @override
  State<TestIntroPage> createState() => _TestIntroPageState();
}

class _TestIntroPageState extends State<TestIntroPage> {
  bool alreadyAwarded = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    checkXpEligibility();
  }

  Future<void> checkXpEligibility() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;
    final response = await http.get(
      Uri.parse('http://10.0.2.2:3000/userstats/test-xp-status/$userId/${widget.category}'),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        alreadyAwarded = data['alreadyAwarded'] ?? false;
        loading = false;
      });
    } else {
      setState(() { loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: const Text('Testul Capitoului'),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pregătit pentru test?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              'Vei parcurge întrebări de diferite tipuri și dificultăți din capitolul selectat. Răspunde cât mai corect pentru a debloca următorul capitol!',
              style: TextStyle(fontSize: 16),
            ),
            const Spacer(),
            if (loading)
              const Center(child: CircularProgressIndicator()),
            if (!loading && alreadyAwarded)
              const Text(
                'Ai mai finalizat acest test. XP nu va fi acordat din nou.',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ElevatedButton(
              onPressed: (!loading && alreadyAwarded)
                  ? null
                  : () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TestQuestionPage(
                            questions: widget.questions,
                            currentIndex: 0,
                            collectedAnswers: [],
                            category: widget.category,
                            canGetXpForTest: !alreadyAwarded,
                          ),
                        ),
                      );
                    },
              child: const Text('Începe testul'),
            ),
          ],
        ),
      ),
    );
  }
}
