import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lesson_model.dart';
import 'lesson_service.dart';
import 'lesson_page.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AllLessonsPage extends StatefulWidget {
  const AllLessonsPage({super.key});

  @override
  State<AllLessonsPage> createState() => _AllLessonsPageState();
}

class _AllLessonsPageState extends State<AllLessonsPage> {
  late Future<List<Lesson>> _futureLessons;
  List<String> unlockedCategories = [];

  final List<String> allCategories = [
    'animals',
    'fruits_veggies',
    'colors',
    'objects',
    'buildings',
    'time',
    'family',
    'body_parts',
    'food_drinks',
    'clothes',
    'transport',
  ];

  late Map<String, List<Lesson>> groupedLessons = {};

  @override
  void initState() {
    super.initState();
    _futureLessons = LessonService.fetchAllLessons();
    fetchUnlockedContent();
  }

  Future<void> fetchUnlockedContent() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? 'guest';

    final url = Uri.parse('http://10.0.2.2:3000/unlocked-content/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        unlockedCategories = List<String>.from(data['unlockedLessons']);
      });
    } else {
      print('❌ Eroare la încărcarea categoriilor deblocate');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: const Text('Lecții disponibile'),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: FutureBuilder<List<Lesson>>(
        future: _futureLessons,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFDF2935)),
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Text(
                'Eroare: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final lessons = snapshot.data!;
          groupedLessons.clear();

          for (var lesson in lessons) {
            groupedLessons.putIfAbsent(lesson.category, () => []).add(lesson);
          }

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            children:
                allCategories.map((category) {
                  final isUnlocked = unlockedCategories.contains(category);
                  final lessonsInCategory = groupedLessons[category] ?? [];

                  return Opacity(
                    opacity: isUnlocked ? 1 : 0.5,
                    child: Card(
                      color: Colors.white.withOpacity(0.9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ExpansionTile(
                        initiallyExpanded: isUnlocked,
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _formatCategory(category),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isUnlocked
                                          ? Colors.black87
                                          : Colors.grey.shade700,
                                ),
                              ),
                            ),
                            if (!isUnlocked)
                              const Icon(Icons.lock, color: Colors.grey),
                          ],
                        ),
                        children:
                            lessonsInCategory.map((lesson) {
                              return ListTile(
                                title: Text(
                                  lesson.title,
                                  style: TextStyle(
                                    color:
                                        isUnlocked
                                            ? Colors.black87
                                            : Colors.grey.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Categorie: ${lesson.category}',
                                  style: TextStyle(
                                    color:
                                        isUnlocked
                                            ? Colors.grey.shade600
                                            : Colors.grey.shade500,
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                enabled: isUnlocked,
                                onTap:
                                    isUnlocked
                                        ? () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (_) => LessonPage(
                                                    lesson: lesson,
                                                  ),
                                            ),
                                          );
                                        }
                                        : null,
                              );
                            }).toList(),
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
