import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'core/constants/ad_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/news_repository.dart';
import 'features/feed/feed_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseInitError;
  try {
    await Firebase.initializeApp();
  } catch (error) {
    firebaseInitError = error.toString();
  }

  if (AdConfig.isSupportedPlatform) {
    await MobileAds.instance.initialize();
  }

  runApp(
    AlGranoApp(
      firebaseInitError: firebaseInitError,
      repository: firebaseInitError == null ? FirestoreNewsRepository() : null,
    ),
  );
}

class AlGranoApp extends StatefulWidget {
  const AlGranoApp({
    super.key,
    this.repository,
    this.firebaseInitError,
    this.enableAds = true,
  });

  final NewsRepository? repository;
  final String? firebaseInitError;
  final bool enableAds;

  @override
  State<AlGranoApp> createState() => _AlGranoAppState();
}

class _AlGranoAppState extends State<AlGranoApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      final currentlyDark =
          _themeMode == ThemeMode.dark ||
          (_themeMode == ThemeMode.system &&
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                  Brightness.dark);
      _themeMode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return MaterialApp(
      title: 'Al Grano Perú',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: widget.firebaseInitError != null || widget.repository == null
          ? _FirebaseSetupScreen(error: widget.firebaseInitError ?? '')
          : FeedScreen(
              repository: widget.repository!,
              isDarkMode: isDark,
              onToggleTheme: _toggleTheme,
              enableAds: widget.enableAds,
            ),
    );
  }
}

class _FirebaseSetupScreen extends StatelessWidget {
  const _FirebaseSetupScreen({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Al Grano Perú')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.settings_suggest_rounded,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Falta enlazar Firebase Android',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Agrega tu app Android (pe.algrano.al_grano_peru) en '
                    'Firebase Console y coloca google-services.json en '
                    'mobile/android/app/google-services.json.',
                    textAlign: TextAlign.center,
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      error,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
