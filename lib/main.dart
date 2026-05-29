import 'package:flutter/material.dart';
import 'package:licenta/profile_page.dart';
import 'package:licenta/settings_page.dart';
import 'signup_page.dart';
import 'login_page.dart';
import 'home_page.dart';
import 'all_lessons_page.dart';
import 'all_tests_page.dart';
import 'games_page.dart';
import 'statistics_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LingoLearner',
      theme: ThemeData(
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.white,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.black87),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFFDF2935),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      initialRoute: '/signup',
      routes: {
        '/signup': (context) => const SignUpPage(),
        '/login': (context) => const LoginPage(),
        '/home': (context) => const HomePage(),
        '/lessons': (context) => const AllLessonsPage(),
        '/tests':
            (context) => const AllTestsPage(), // 🔁 userId se citește intern
        '/games': (context) => const GamesPage(),
        '/statistics': (context) => const StatisticsPage(),
        '/profile': (context) => const ProfilePage(), // de creat
        '/settings': (context) => const SettingsPage(), // opțional
      },
    );
  }
}
