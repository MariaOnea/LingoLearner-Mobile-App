import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  String displayName = '';
  int xp = 0;
  int level = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    fetchUserStats();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchUserStats(); // ✅ reîncarcă XP și level când revii
    }
  }

  Future<void> fetchUserStats() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    final response = await http.get(
      Uri.parse('http://10.0.2.2:3000/userstats/$userId'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        displayName = data['displayName'] ?? '';
        xp = data['xp'] ?? 0;
        level = data['level'] ?? 1;
      });
    }
  }

  Future<void> _navigateWithUserId(
    BuildContext context,
    String routeName,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId != null) {
      await Navigator.pushNamed(
        context,
        routeName,
        arguments: {'userId': userId},
      );
      fetchUserStats(); // ✅ actualizează când te întorci din pagini secundare
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User ID indisponibil')));
    }
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _openProfileMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMenuOption(
                  icon: Icons.person,
                  text: 'Profil',
                  onTap: () {
                    Navigator.pop(context);
                    _navigateWithUserId(context, '/profile');
                  },
                ),
                _buildMenuOption(
                  icon: Icons.settings,
                  text: 'Setări',
                  onTap: () {
                    Navigator.pop(context);
                    _navigateWithUserId(context, '/settings');
                  },
                ),
                _buildMenuOption(
                  icon: Icons.logout,
                  text: 'Delogare',
                  onTap: () {
                    Navigator.pop(context);
                    _logout(context);
                  },
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(text, style: const TextStyle(fontSize: 16)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final xpProgress = (xp % 100) / 100;

    return Scaffold(
      backgroundColor: const Color(0xFFEFF5FF),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Bună, ${displayName.isNotEmpty ? displayName : 'utilizator'}!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      GestureDetector(
                        onTap: _openProfileMenu,
                        child: Image.asset(
                          'assets/setari.png',
                          width: 32,
                          height: 32,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Nivel $level'),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: xpProgress,
                      backgroundColor: Colors.pink.shade100,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.pink,
                      ),
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      children: [
                        const MenuCard(
                          title: 'Lecții',
                          imagePath: 'assets/lectii.png',
                        ),
                        MenuCard(
                          title: 'Teste',
                          imagePath: 'assets/teste.png',
                          onTap: () => _navigateWithUserId(context, '/tests'),
                        ),
                        const MenuCard(
                          title: 'Jocuri',
                          imagePath: 'assets/game.png',
                        ),
                        MenuCard(
                          title: 'Statistici',
                          imagePath: 'assets/alfabet.png',
                          onTap:
                              () => _navigateWithUserId(context, '/statistics'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            right: -90,
            child: Image.asset(
              'assets/pinguin.png',
              width: 500,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}

class MenuCard extends StatelessWidget {
  final String title;
  final String imagePath;
  final VoidCallback? onTap;

  const MenuCard({
    super.key,
    required this.title,
    required this.imagePath,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap:
          onTap ??
          () {
            if (title == 'Lecții') {
              Navigator.pushNamed(context, '/lessons');
            } else if (title == 'Jocuri') {
              Navigator.pushNamed(context, '/games');
            } else if (title == 'Statistici') {
              Navigator.pushNamed(context, '/statistics');
            }
          },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF8BB9F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(imagePath, width: 64, height: 64),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
