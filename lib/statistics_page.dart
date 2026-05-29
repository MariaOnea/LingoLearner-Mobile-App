import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  Map<String, dynamic>? stats;

  @override
  void initState() {
    super.initState();
    fetchStatistics();
  }

  Future<void> fetchStatistics() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? 'guest';

    try {
      final response = await http.get(
        Uri.parse('http://10.0.2.2:3000/user-statistics/$userId'),
      );

      if (response.statusCode == 200) {
        setState(() {
          stats = json.decode(response.body);
        });
      } else {
        print('❌ Eroare server: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Eroare rețea: $e');
    }
  }

  Widget buildAccuracyCard(
    String label,
    double value,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: color.withOpacity(0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 36, color: Colors.white),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${(value * 100).toStringAsFixed(1)}%",
                  style: const TextStyle(fontSize: 16, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTrophyRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const [
        Icon(Icons.emoji_events, size: 32, color: Colors.amber),
        SizedBox(width: 8),
        Text(
          "Trofeele tale de progres",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (stats == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final accuracy = stats!['accuracy'] as Map<String, dynamic>;
    final categoryAccuracy = stats!['categoryAccuracy'] as Map<String, dynamic>;
    final difficultActivities = stats!['difficultActivities'] as List;

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      appBar: AppBar(
        title: const Text("Statistici"),
        backgroundColor: const Color(0xFF8BB9F9),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            buildTrophyRow(),
            const SizedBox(height: 16),

            Text(
              "Acuratețe pe dificultate",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            buildAccuracyCard(
              "Ușor",
              (accuracy['easy'] as num).toDouble(),
              Icons.star,
              Colors.green,
            ),
            buildAccuracyCard(
              "Mediu",
              (accuracy['medium'] as num).toDouble(),
              Icons.leaderboard,
              Colors.orange,
            ),
            buildAccuracyCard(
              "Greu",
              (accuracy['hard'] as num).toDouble(),
              Icons.warning,
              Colors.redAccent,
            ),

            const SizedBox(height: 24),
            Text(
              "Cele mai grele activități",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...difficultActivities.map<Widget>((a) {
              return ListTile(
                title: Text("Lecție: ${a['lessonId']}"),
                subtitle: Text("Activitate: ${a['activityId']}"),
                trailing: Text(
                  "${((a['avgScore'] as num).toDouble() * 100).toStringAsFixed(1)}%",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }).toList(),

            const SizedBox(height: 24),
            Text(
              "Acuratețe pe capitole",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ...categoryAccuracy.entries.map((entry) {
              return ListTile(
                leading: const Icon(Icons.book),
                title: Text(
                  entry.key.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                trailing: Text(
                  "${((entry.value as num).toDouble() * 100).toStringAsFixed(1)}%",
                  style: TextStyle(
                    color: ((entry.value as num).toDouble()) >= 0.85 ? Colors.green : Colors.orange,
                  ),
                ),
              );
            }).toList(),

            const SizedBox(height: 40),
            Center(child: Image.asset('assets/pinguin.png', width: 120)),
          ],
        ),
      ),
    );
  }
}
