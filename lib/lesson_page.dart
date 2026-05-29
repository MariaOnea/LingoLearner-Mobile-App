import 'package:flutter/material.dart';
import 'lesson_model.dart';
import 'activity_page.dart';
import 'package:audioplayers/audioplayers.dart';

class LessonPage extends StatelessWidget {
  final Lesson lesson;

  const LessonPage({super.key, required this.lesson});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              '📘 Vocabular',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: lesson.vocabulary.length,
              itemBuilder: (context, index) {
                final word = lesson.vocabulary[index];
                return ListTile(
                  leading: Image.asset(
                    'assets/images/${word['image']}',
                    width: 50,
                  ),
                  title: Text(word['word']),
                  subtitle: Text(word['translation']),
                  trailing: IconButton(
                    icon: const Icon(Icons.volume_up),
                    onPressed: () async {
                      final player = AudioPlayer();
                      await player.play(AssetSource('audio/${word['audio']}'));
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ActivityPage(lesson: lesson),
                  ),
                );
              },
              child: const Text("Începe exercițiile"),
            ),
          ),
        ],
      ),
    );
  }
}
