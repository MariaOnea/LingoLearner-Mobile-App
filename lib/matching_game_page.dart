import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/xp_service.dart';

class MatchingGamePage extends StatefulWidget {
  final String chapter;

  const MatchingGamePage({super.key, required this.chapter});

  @override
  State<MatchingGamePage> createState() => _MatchingGamePageState();
}

class _MatchingGamePageState extends State<MatchingGamePage> {
  List<Map<String, String>> pairs = [];
  List<String> englishWords = [];
  List<String> romanianWords = [];

  String? selectedEn;
  String? selectedRo;
  Set<String> matched = {};

  bool isLoading = true;
  int currentLevel = 1;
  bool noMoreLevels = false;

  @override
  void initState() {
    super.initState();
    fetchAndLoadCurrentLevel(); // NEW: always fetch current level from backend
  }

  Future<void> fetchAndLoadCurrentLevel() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;
    final chapter = widget.chapter;
    final progressResponse = await http.get(
      Uri.parse('http://10.0.2.2:3000/game-progress/$userId/matching_pairs/$chapter'),
    );
    int level = 1;
    if (progressResponse.statusCode == 200) {
      final progressData = jsonDecode(progressResponse.body);
      level = progressData['currentLevel'] ?? 1;
    }
    await loadGame(level: level);
  }

  Future<void> loadGame({int? level}) async {
    setState(() {
      isLoading = true;
      noMoreLevels = false;
      matched.clear();
      selectedEn = null;
      selectedRo = null;
      englishWords.clear();
      romanianWords.clear();
    });

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    final chapter = widget.chapter;

    if (level != null) {
      currentLevel = level;
    }

    final response = await http.get(
      Uri.parse(
        'http://10.0.2.2:3000/games/matching-pairs/$chapter?userId=$userId',
      ),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      pairs =
          data
              .map((e) => {'en': e['en'].toString(), 'ro': e['ro'].toString()})
              .toList();

      englishWords = [...pairs.map((e) => e['en']!)];
      romanianWords = [...pairs.map((e) => e['ro']!)];
      englishWords.shuffle();
      romanianWords.shuffle();
    } else if (response.statusCode == 404) {
      setState(() {
        noMoreLevels = true;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Eroare la încărcarea nivelului $currentLevel: ${response.statusCode}',
          ),
        ),
      );
    }

    setState(() => isLoading = false);
  }

  void checkMatch() async {
    if (selectedEn == null || selectedRo == null) return;

    final pair = pairs.firstWhere(
      (p) => p['en'] == selectedEn && p['ro'] == selectedRo,
      orElse: () => {},
    );

    if (pair.isNotEmpty) {
      matched.add(selectedEn!);
      setState(() {
        selectedEn = null;
        selectedRo = null;
      });

      if (matched.length == pairs.length) {
        await awardXP('matching_pairs');

        final prefs = await SharedPreferences.getInstance();
        final userId = prefs.getString('userId');

        if (userId != null) {
          await http.post(
            Uri.parse('http://10.0.2.2:3000/game-progress/complete-level'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': userId,
              'gameType': 'matching_pairs',
              'chapter': widget.chapter,
              'level': currentLevel,
            }),
          );
        }

        showDialog(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('Bravo!'),
                content: const Text('Ai terminat nivelul și ai primit XP!'),
                actions: [
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await fetchAndLoadCurrentLevel(); // always reload from backend after level complete
                    },
                    child: const Text('Nivel următor'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    child: const Text('Ieși'),
                  ),
                ],
              ),
        );
      }
    } else {
      setState(() {
        selectedEn = null;
        selectedRo = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Matching Pairs - Nivel $currentLevel')),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : noMoreLevels
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '🎉 Felicitări!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text('Ai terminat toate nivelurile disponibile.'),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Înapoi'),
                    ),
                  ],
                ),
              )
              : Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children:
                            englishWords.map((word) {
                              final isSelected = selectedEn == word;
                              final isMatched = matched.contains(word);
                              return buildCard(
                                word,
                                isSelected,
                                isMatched,
                                onTap: () {
                                  if (!isMatched) {
                                    setState(() => selectedEn = word);
                                    checkMatch();
                                  }
                                },
                              );
                            }).toList(),
                      ),
                    ),
                    const VerticalDivider(),
                    Expanded(
                      child: Column(
                        children:
                            romanianWords.map((word) {
                              final isSelected = selectedRo == word;
                              final isMatched = pairs.any(
                                (p) =>
                                    matched.contains(p['en']) &&
                                    p['ro'] == word,
                              );
                              return buildCard(
                                word,
                                isSelected,
                                isMatched,
                                onTap: () {
                                  if (!isMatched) {
                                    setState(() => selectedRo = word);
                                    checkMatch();
                                  }
                                },
                              );
                            }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  Widget buildCard(
    String word,
    bool isSelected,
    bool isMatched, {
    required VoidCallback onTap,
  }) {
    return Card(
      color:
          isMatched
              ? Colors.green.shade200
              : (isSelected ? Colors.blue.shade100 : Colors.white),
      child: ListTile(title: Center(child: Text(word)), onTap: onTap),
    );
  }
}
