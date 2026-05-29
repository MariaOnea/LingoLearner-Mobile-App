import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:licenta/test_intro_page.dart';
import 'package:licenta/lesson_service.dart';
import 'package:licenta/services/test_service.dart';
import 'lesson_model.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AllTestsPage extends StatefulWidget {
  const AllTestsPage({super.key});

  @override
  State<AllTestsPage> createState() => _AllTestsPageState();
}

class _AllTestsPageState extends State<AllTestsPage> {
  late Future<List<Lesson>> _futureLessons;
  List<String> unlockedTests = [];

  @override
  void initState() {
    super.initState();
    _futureLessons = LessonService.fetchAllLessons();
    fetchUnlockedContent();
  }

  Future<void> fetchUnlockedContent() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? 'guest';

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:3000/unlocked-content/$userId'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          unlockedTests = List<String>.from(data['unlockedTests']);
        });
      } else {
        print('❌ Eroare backend: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Eroare conexiune: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: const Text('Teste disponibile'),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Lesson>>(
        future: _futureLessons,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Eroare: ${snapshot.error}'));
          }

          final allLessons = snapshot.data ?? [];
          final allCategories = allLessons.map((l) => l.category).toSet();

          return ListView(
            padding: const EdgeInsets.all(16),
            children:
                allCategories.map((category) {
                  final isUnlocked = unlockedTests.contains(category);

                  return Opacity(
                    opacity: isUnlocked ? 1.0 : 0.4,
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(
                          _formatCategory(category),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        enabled: isUnlocked,
                        onTap:
                            isUnlocked
                                ? () async {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  final userId =
                                      prefs.getString('userId') ?? 'guest';
                                  try {
                                    final questions = await getAdaptedTest(
                                      userId,
                                      category,
                                    );
                                    if (!context.mounted) return;
                                    print('Launching test for category: $category');
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => TestIntroPage(
                                              category: category,
                                              questions: questions,
                                            ),
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Eroare la încărcarea testului: $e',
                                        ),
                                      ),
                                    );
                                  }
                                }
                                : null,
                      ),
                    ),
                  );
                }).toList(),
          );
        },
      ),
    );
  }

  String _formatCategory(String key) {
    return key
        .replaceAll('_', ' ')
        .splitMapJoin(
          RegExp(r'\b\w'),
          onMatch: (m) => m.group(0)!.toUpperCase(),
          onNonMatch: (n) => n,
        );
  }
}
