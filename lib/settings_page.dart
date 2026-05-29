import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setări')),
      body: const Center(
        child: Text(
          'Setări disponibile în curând...',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
