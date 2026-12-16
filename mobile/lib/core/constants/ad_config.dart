import 'package:flutter/foundation.dart';

/// Configuración de bloques de anuncios de Google AdMob.
/// Usa IDs oficiales de prueba por defecto; en release pasa los reales con `--dart-define`.
class AdConfig {
  AdConfig._();

  static const int adIntervalCards = 5;

  static const String _androidBannerId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );

  static const String _iosBannerId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: 'ca-app-pub-3940256099942544/2934735716',
  );

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosBannerId;
    }
    return _androidBannerId;
  }
}
