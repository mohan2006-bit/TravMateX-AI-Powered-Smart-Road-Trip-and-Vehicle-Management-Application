import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'maps/map_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'settings/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const TravMateXApp());
}

class TravMateXApp extends StatefulWidget {
  const TravMateXApp({super.key});

  static TravMateXAppState? of(BuildContext context) {
    return context.findAncestorStateOfType<TravMateXAppState>();
  }

  @override
  State<TravMateXApp> createState() => TravMateXAppState();
}

class TravMateXAppState extends State<TravMateXApp> {
  final AppPreferences _preferences = AppPreferences();

  bool _darkMode = false;
  bool _loadingTheme = true;

  @override
  void initState() {
    super.initState();
    _loadSavedTheme();
  }

  Future<void> _loadSavedTheme() async {
    final savedDarkMode = await _preferences.getDarkMode();

    if (!mounted) return;

    setState(() {
      _darkMode = savedDarkMode;
      _loadingTheme = false;
    });
  }

  Future<void> changeTheme(bool enableDarkMode) async {
    await _preferences.setDarkMode(enableDarkMode);

    if (!mounted) return;

    setState(() {
      _darkMode = enableDarkMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingTheme) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'TravMateX',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TravMateX',

      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,

      themeMode: _darkMode
          ? ThemeMode.dark
          : ThemeMode.light,

      home: const SplashScreen(),

      routes: {
        '/map': (_) => const MapScreen(),
      },
    );
  }
}