import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'services/submitLessonPerformance.dart';
import 'services/xp_service.dart';
import 'test_finish_page.dart';

class TestQuestionPage extends StatefulWidget {
  final List<dynamic> questions;
  final int currentIndex;
  final List<Map<String, dynamic>> collectedAnswers;
  final String category;
  final bool canGetXpForTest;

  const TestQuestionPage({
    super.key,
    required this.questions,
    required this.currentIndex,
    required this.collectedAnswers,
    required this.category,
    required this.canGetXpForTest,
  });

  @override
  State<TestQuestionPage> createState() => _TestQuestionPageState();
}

class _TestQuestionPageState extends State<TestQuestionPage> {
  bool isAnswered = false;
  bool isCorrect = false;
  final TextEditingController _controller = TextEditingController();
  bool isButtonDisabled = false;

  void _handleWrittenAnswer(String correctAnswer) {
    final userInput = _controller.text.trim().toLowerCase();
    final result = userInput == correctAnswer.toLowerCase();
    setState(() {
      isAnswered = true;
      isCorrect = result;
    });
  }

  void _handleImageAnswer(String selected, String correct) {
    final result = selected == correct;
    setState(() {
      isAnswered = true;
      isCorrect = result;
    });
  }

  Future<void> _goToNextQuestion(Map question) async {
    if (isButtonDisabled) return;
    setState(() { isButtonDisabled = true; });
    final activityId = question['activityId'] ?? question['id'] ?? 'unknown';
    final lessonId = question['lessonId'] ?? 'lesson_unknown';
    final difficulty = question['difficulty'] ?? 'easy';

    await submitLessonPerformance(
      lessonId: lessonId,
      activityId: activityId,
      difficulty: difficulty,
      attempts: isCorrect ? 1 : 2,
      context: 'test',
    );

    final updatedAnswers = [
      ...widget.collectedAnswers,
      {
        'lessonId': lessonId,
        'activityId': activityId,
        'difficulty': difficulty,
        'score': isCorrect ? 1.0 : 0.0,
        'timeSpent': 10.0,
      },
    ];

    final isLast = widget.currentIndex + 1 >= widget.questions.length;

    if (!isLast) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => TestQuestionPage(
                questions: widget.questions,
                currentIndex: widget.currentIndex + 1,
                collectedAnswers: updatedAnswers,
                category: widget.category,
                canGetXpForTest: widget.canGetXpForTest,
              ),
        ),
      );
    } else {
      print('Navigating to TestFinishPage with category: \'${widget.category}\'');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TestFinishPage(
            answers: updatedAnswers,
            category: widget.category,
            canGetXpForTest: widget.canGetXpForTest,
          ),
        ),
      );
    }
    setState(() { isButtonDisabled = false; });
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.questions[widget.currentIndex];
    final type = question['type'];
    final promptType = question['promptType'];
    final questionText = question['question'] ?? 'Fără întrebare';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Întrebarea ${widget.currentIndex + 1}/${widget.questions.length}',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              questionText,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            if (promptType == 'image_prompt' && question['image'] != null)
              Image.asset('assets/images/${question['image']}', width: 120),
            if (promptType == 'audio_prompt' && question['audio'] != null)
              IconButton(
                icon: const Icon(Icons.volume_up, size: 36),
                onPressed: () {
                  final player = AudioPlayer();
                  player.play(AssetSource('audio/${question['audio']}'));
                },
              ),

            const SizedBox(height: 20),

            if (type == 'image_choice')
              Wrap(
                spacing: 12,
                children:
                    (question['options'] as List).map<Widget>((img) {
                      return GestureDetector(
                        onTap:
                            isAnswered
                                ? null
                                : () => _handleImageAnswer(
                                  img,
                                  question['correctOption'],
                                ),
                        child: Image.asset(
                          'assets/images/$img',
                          width: 90,
                          color:
                              isAnswered
                                  ? (img == question['correctOption']
                                      ? Colors.green.withOpacity(0.6)
                                      : Colors.red.withOpacity(0.4))
                                  : null,
                        ),
                      );
                    }).toList(),
              ),

            if (type == 'write_word') ...[
              TextField(
                controller: _controller,
                enabled: !isAnswered,
                decoration: const InputDecoration(labelText: "Scrie răspunsul"),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed:
                    isAnswered
                        ? null
                        : () => _handleWrittenAnswer(question['correctAnswer']),
                child: const Text('Verifică'),
              ),
            ],

            const SizedBox(height: 20),
            if (isAnswered)
              Text(
                isCorrect ? '✅ Corect!' : '❌ Greșit',
                style: TextStyle(
                  color: isCorrect ? Colors.green : Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const Spacer(),

            if (isAnswered)
              ElevatedButton(
                onPressed: isButtonDisabled ? null : () => _goToNextQuestion(question),
                child: Text(
                  widget.currentIndex + 1 < widget.questions.length
                      ? 'Următoarea întrebare'
                      : 'Finalizare test',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
