import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'services/xp_service.dart'; // ✅ importat pentru XP

class TestFinishPage extends StatelessWidget {
  final List<Map<String, dynamic>> answers;
  final String category; // ex: "animals"
  final bool canGetXpForTest;

  const TestFinishPage({
    super.key,
    required this.answers,
    required this.category,
    required this.canGetXpForTest,
  });

  Future<void> submitAnswers(BuildContext context, double finalScore) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? 'guest';

    print('📝 [TestFinishPage] Submitting test answers for category: $category');
    print('📊 Final score: $finalScore');

    if (canGetXpForTest) {
      // ✅ Încearcă acordare XP (cu lessonId = category pentru validare corectă) înainte de a salva rezultatul final
      final response = await awardXP(
        'test',
        lessonId: category, // esențial pentru verificare XP
        category: category,
        context: 'test',
      );

      if (context.mounted) {
        if (response?.statusCode == 409) {
          // XP deja acordat anterior
          await showDialog(
            context: context,
            builder:
                (_) => AlertDialog(
                  title: const Text('📝 Test completat anterior'),
                  content: const Text(
                    'Ai mai finalizat acest test. XP nu a fost acordat din nou.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
          );
        } else {
          // XP acordat cu succes sau fallback
          await showDialog(
            context: context,
            builder:
                (_) => AlertDialog(
                  title: const Text('🎉 Test trimis'),
                  content: const Text(
                    'Ai primit 40 XP dacă este prima dată când finalizezi acest test!',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
          );
        }
      }
    } else {
      // Show XP deja acordat dialog immediately
      if (context.mounted) {
        await showDialog(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('📝 Test completat anterior'),
                content: const Text(
                  'Ai mai finalizat acest test. XP nu a fost acordat din nou.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    }

    // Only save the final test result after XP logic
    final testScoreResponse = await http.post(
      Uri.parse('http://10.0.2.2:3000/userperformance'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'userId': userId,
        'lessonId': category,
        'chapter': category,
        'context': 'test',
        'score': finalScore,
        'completedAt': DateTime.now().toIso8601String(),
        'activityId': 'test_final',
      }),
    );

    print('✅ Test score submission response:');
    print('Status: ${testScoreResponse.statusCode}');
    print('Body: ${testScoreResponse.body}');

    // Navighează înapoi la home
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = answers.fold<double>(
      0.0,
      (sum, a) => sum + (a['score'] as num).toDouble(),
    );
    final double average = total / answers.length;

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: const Text('Test Finalizat'),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Scor final: ${(average * 100).toStringAsFixed(1)}%',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () async {
                await submitAnswers(context, average);
              },
              child: const Text('Trimite și revino la Home'),
            ),
          ],
        ),
      ),
    );
  }
}
