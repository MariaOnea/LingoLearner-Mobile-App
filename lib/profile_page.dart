import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String displayName = '';
  String avatar = 'pinguin_1';
  int xp = 0;
  int level = 1;
  List<String> badges = [];
  bool isEditing = false;

  final TextEditingController _nameController = TextEditingController();
  final List<String> avatarOptions = List.generate(
    6,
    (i) => 'pinguin_${i + 1}',
  );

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
        avatar = data['avatar'] ?? 'pinguin_1';
        xp = data['xp'] ?? 0;
        level = data['level'] ?? 1;
        badges = List<String>.from(data['badges'] ?? []);
        _nameController.text = displayName;
      });
    }
  }

  Future<void> saveChanges() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null) return;

    final url = 'http://10.0.2.2:3000/userstats/profile/$userId';
    final body = jsonEncode({
      'displayName': _nameController.text,
      'avatar': avatar,
    });

    print('[PATCH] $url');
    print('BODY: $body');

    final response = await http.patch(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    print('STATUS: ${response.statusCode}');
    print('RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      setState(() {
        isEditing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Modificările au fost salvate!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      await fetchUserStats(); // refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Salvarea a eșuat (${response.statusCode})'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    fetchUserStats();
  }

  @override
  Widget build(BuildContext context) {
    final xpProgress = (xp % 100) / 100;

    return Scaffold(
      appBar: AppBar(title: const Text('Profilul meu')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Column(
              children: [
                CircleAvatar(
                  backgroundImage: AssetImage('assets/$avatar.png'),
                  radius: 80,
                ),
                const SizedBox(height: 12),
                Text(
                  displayName.isEmpty ? 'Nume necunoscut' : displayName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Nivel: $level    XP: $xp'),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: xpProgress),
            const SizedBox(height: 20),
            const Text(
              'Trofee câștigate:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  badges.isEmpty
                      ? [const Text('Niciun trofeu încă')]
                      : badges.map((b) => Chip(label: Text(b))).toList(),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => setState(() => isEditing = !isEditing),
              icon: Icon(isEditing ? Icons.close : Icons.edit),
              label: Text(isEditing ? 'Renunță' : 'Editare profil'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
            if (isEditing) const SizedBox(height: 20),

            if (isEditing)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nume afișat:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: _nameController),
                  const SizedBox(height: 20),
                  const Text(
                    'Alege un avatar:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 120,
                    child: PageView.builder(
                      itemCount: avatarOptions.length,
                      controller: PageController(viewportFraction: 0.3),
                      onPageChanged: (index) {
                        setState(() {
                          avatar = avatarOptions[index];
                        });
                      },
                      itemBuilder: (context, index) {
                        final name = avatarOptions[index];
                        final isSelected = name == avatar;

                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  isSelected ? Colors.blue : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: isSelected ? 40 : 30,
                            backgroundImage: AssetImage('assets/$name.png'),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: saveChanges,
                    icon: const Icon(Icons.save),
                    label: const Text('Salvează modificările'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
