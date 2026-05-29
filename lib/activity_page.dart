import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'lesson_model.dart';
import 'services/performance_service.dart';
import 'services/xp_service.dart'; // ✅ nou
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ActivityPage extends StatefulWidget {
  final Lesson lesson;

  const ActivityPage({super.key, required this.lesson});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  int currentIndex = 0;
  final TextEditingController _controller = TextEditingController();
  String? feedbackMessage;
  bool isCurrentAnswerCorrect = false;
  int attempts = 0;
  bool alreadyAwarded = false;

  @override
  void initState() {
    super.initState();
    checkXpEligibility();
  }

  Future<void> checkXpEligibility() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;
    final url = Uri.parse('http://10.0.2.2:3000/userstats/lesson-xp-status/' + userId + '/' + widget.lesson.id);
    final response = await http.get(url);
    if (response.statusCode == 200) {
      setState(() {
        alreadyAwarded = jsonDecode(response.body)['alreadyAwarded'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.lesson.activities[currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: Text(
          "Activitate ${currentIndex + 1}/${widget.lesson.activities.length}",
        ),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _buildActivity(activity),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed:
              isCurrentAnswerCorrect
                  ? () async {
                    await submitLessonPerformance(
                      lessonId: widget.lesson.id,
                      activityId: activity['id'] ?? 'act_${currentIndex + 1}',
                      difficulty: activity['difficulty'] ?? 'easy',
                      attempts: attempts == 0 ? 1 : attempts,
                    );

                    if (currentIndex < widget.lesson.activities.length - 1) {
                      setState(() {
                        currentIndex++;
                        _controller.clear();
                        feedbackMessage = null;
                        isCurrentAnswerCorrect = false;
                        attempts = 0;
                      });
                    } else {
                      // ✅ Final de lecție: verifică dacă XP e permis
                      if (alreadyAwarded) {
                        showDialog(
                          context: context,
                          builder:
                              (_) => AlertDialog(
                                title: const Text(
                                  '📝 Lecție completată anterior',
                                ),
                                content: const Text(
                                  'Ai terminat lecția, dar ai mai primit XP anterior.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      Navigator.pop(context);
                                    },
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                        );
                      } else {
                        final response = await awardXP(
                          'lesson',
                          lessonId: widget.lesson.id,
                          context: 'lesson',
                        );
                        showDialog(
                          context: context,
                          builder:
                              (_) => AlertDialog(
                                title: const Text('🎉 Felicitări!'),
                                content: const Text(
                                  'Ai terminat lecția și ai primit 30 XP (dacă era prima dată)!',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      Navigator.pop(context);
                                    },
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                        );
                      }
                    }
                  }
                  : null,
          child: Text(
            currentIndex < widget.lesson.activities.length - 1
                ? "Următoarea"
                : "Gata",
          ),
        ),
      ),
    );
  }

  Widget _buildActivity(Map activity) {
    switch (activity['type']) {
      case 'image_choice':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity['question'],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children:
                  (activity['options'] as List).map((img) {
                    return GestureDetector(
                      onTap: () {
                        attempts++;
                        final correct = img == activity['correctOption'];
                        setState(() {
                          isCurrentAnswerCorrect = correct;
                          feedbackMessage =
                              correct
                                  ? "✅ Corect!"
                                  : "❌ Greșit. Încearcă din nou.";
                        });
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset("assets/images/$img", width: 90),
                      ),
                    );
                  }).toList(),
            ),
            if (feedbackMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  feedbackMessage!,
                  style: TextStyle(
                    color:
                        feedbackMessage!.startsWith("✅")
                            ? Colors.green
                            : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        );

      case 'write_word':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (activity['promptType'] == 'image_prompt')
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  "assets/images/${activity['image']}",
                  width: 120,
                ),
              ),
            if (activity['promptType'] == 'audio_prompt')
              IconButton(
                icon: const Icon(Icons.volume_up, size: 32),
                onPressed: () async {
                  final player = AudioPlayer();
                  await player.play(AssetSource('audio/${activity['audio']}'));
                },
              ),
            const SizedBox(height: 12),
            Text(
              activity['question'],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(labelText: "Scrie răspunsul"),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                attempts++;
                final value = _controller.text.trim().toLowerCase();
                final correct = value == activity['correctAnswer'];
                setState(() {
                  isCurrentAnswerCorrect = correct;
                  feedbackMessage =
                      correct ? "✅ Corect!" : "❌ Greșit. Încearcă din nou.";
                });
              },
              child: const Text("Verifică"),
            ),
            if (feedbackMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Text(
                  feedbackMessage!,
                  style: TextStyle(
                    color:
                        feedbackMessage!.startsWith("✅")
                            ? Colors.green
                            : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        );

      default:
        return const Text("Activitate necunoscută.");
    }
  }
}
