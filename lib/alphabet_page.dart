import 'package:flutter/material.dart';

class AlphabetPage extends StatelessWidget {
  const AlphabetPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alfabet')),
      body: const Center(child: Text('Aici se învață alfabetul')),
    );
  }
}
