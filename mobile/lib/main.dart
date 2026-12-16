import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'core/constants/ad_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/news_repository.dart';
import 'features/feed/feed_screen.dart';

FirebaseOptions? _webFirebaseOptionsFromEnv() {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const messagingSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  if (apiKey.isEmpty || appId.isEmpty || messagingSenderId.isEmpty || projectId.isEmpty) {
    return null;
  }

  return const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseInitError;
  try {
    if (kIsWeb) {
      final webOptions = _webFirebaseOptionsFromEnv();
      if (webOptions == null) {
        throw StateError(
          'En Web pasa FIREBASE_API_KEY, FIREBASE_APP_ID, '
          'FIREBASE_MESSAGING_SENDER_ID y FIREBASE_PROJECT_ID con --dart-define.',
        );
      }
      await Firebase.initializeApp(options: webOptions);
    } else {
      await Firebase.initializeApp();
    }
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
