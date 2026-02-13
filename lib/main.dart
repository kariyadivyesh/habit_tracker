import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/intro_screens.dart';
import 'screens/profile_setup_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HabitRoot());
}

class HabitRoot extends StatefulWidget {
  const HabitRoot({super.key});

  @override
  State<HabitRoot> createState() => _HabitRootState();
}

class _HabitRootState extends State<HabitRoot> {
  bool _isLoading = true;
  bool _seenOnboarding = false;
  ThemeMode _themeMode = ThemeMode.system;
  String? _userName;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('seen_onboarding') ?? false;
    final isDark = prefs.getBool('is_dark_theme') ?? false;
    final name = prefs.getString('user_name');

    setState(() {
      _seenOnboarding = seen;
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      _userName = name;
      _isLoading = false;
    });
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);
    setState(() {
      _seenOnboarding = true;
    });
  }

  Future<void> _saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    setState(() {
      _userName = name;
    });
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
    await prefs.setBool('is_dark_theme', _themeMode == ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Loading...'),
              ],
            ),
          ),
        ),
      );
    }

    Widget home;

    if (!_seenOnboarding) {
      home = IntroScreens(
        onFinish: _completeOnboarding,
      );
    } else if (_userName == null || _userName!.trim().isEmpty) {
      home = ProfileSetupScreen(
        onNameSaved: _saveUserName,
      );
    } else {
      home = HomeScreen(
        onToggleTheme: _toggleTheme,
        isDark: _themeMode == ThemeMode.dark,
        userName: _userName!,
      );
    }

    return MaterialApp(
      title: 'Habit Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: Colors.teal,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.teal,
      ),
      themeMode: _themeMode,
      home: home,
    );
  }
}
