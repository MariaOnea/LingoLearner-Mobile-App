import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'matching_game_page.dart';

class GamesPage extends StatefulWidget {
  const GamesPage({super.key});

  @override
  State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> {
  int? currentLevel;
  final int maxLevel = 20; // Poți ajusta în funcție de câte jocuri ai
  bool isLoading = true;
  final String chapter = 'animals';

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    setState(() => isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? 'guest';

    final url = Uri.parse(
      'http://10.0.2.2:3000/game-progress/$userId/matching_pairs/$chapter',
    );
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        currentLevel = data['currentLevel'] ?? 1;
        isLoading = false;
      });
    } else {
      setState(() {
        currentLevel = 1;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mini-jocuri')),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (currentLevel != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(
                          value: currentLevel! / maxLevel,
                          backgroundColor: Colors.grey.shade200,
                          color: Colors.deepPurple,
                          minHeight: 10,
                        ),
                      ),
                      Text(
                        'Nivel $currentLevel din $maxLevel',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Expanded(
                      child: ListView(
                        children: [
                          GameOption(
                            title: 'Matching Pairs',
                            level: currentLevel ?? 1,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => MatchingGamePage(chapter: chapter),
                                ),
                              );

                              // Mic delay pentru a te asigura că progresul s-a salvat
                              await Future.delayed(
                                const Duration(milliseconds: 250),
                              );
                              await loadProgress(); // sincronizare
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}

class GameOption extends StatelessWidget {
  final String title;
  final int level;
  final VoidCallback onTap;

  const GameOption({
    super.key,
    required this.title,
    required this.level,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      color: Colors.purple.shade50,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListTile(
        leading: const Icon(Icons.extension, color: Colors.deepPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            'Nivel curent: $level',
            key: ValueKey(level),
            style: const TextStyle(color: Colors.black54),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
        onTap: onTap,
      ),
    );
  }
}
