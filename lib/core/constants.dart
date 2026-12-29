import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  static const String productionApiBaseUrl =
      'https://volverami.duckdns.org/api';
  static const String localAndroidApiBaseUrl = 'http://10.0.2.2:8000/api';
  static const String localDesktopApiBaseUrl = 'http://127.0.0.1:8000/api';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// On Android (`google_sign_in` 7.x), the Web Client ID must be passed via
  /// `serverClientId` so Google returns an `idToken` matching the backend `aud`.
  static String get resolvedGoogleServerClientId {
    if (googleServerClientId.trim().isNotEmpty) {
      return googleServerClientId.trim();
    }
    return googleClientId.trim();
  }

  /// - Explicit `--dart-define=API_BASE_URL=...` always wins.
  /// - Release builds (`flutter build appbundle --release`) always default to production HTTPS.
  /// - Debug builds (Play in Android Studio / emulator) default to local Laravel.
  static String get apiBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (kReleaseMode) {
      return productionApiBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return localAndroidApiBaseUrl;
    }
    return localDesktopApiBaseUrl;
  }

  static const String tokenStorageKey = 'volver_a_mi_sanctum_token';

  static const List<OptionItem> genderOptions = [
    OptionItem(value: 'mujer', label: 'Mujer'),
    OptionItem(value: 'hombre', label: 'Hombre'),
    OptionItem(value: 'no_binario', label: 'No binario'),
    OptionItem(value: 'prefiero_no_decir', label: 'Prefiero no decir'),
  ];

  static const List<OptionItem> breakupTimeframeOptions = [
    OptionItem(value: 'esta_semana', label: 'Esta semana'),
    OptionItem(value: 'menos_1_mes', label: 'Menos de 1 mes'),
    OptionItem(value: '1_a_3_meses', label: '1 a 3 meses'),
    OptionItem(value: '3_a_6_meses', label: '3 a 6 meses'),
    OptionItem(value: 'mas_6_meses', label: 'Más de 6 meses'),
  ];

  static const List<MoodOption> moodOptions = [
    MoodOption(value: 'en_calma', label: 'En calma', emoji: '🌿'),
    MoodOption(value: 'pensativo', label: 'Pensativo', emoji: '💭'),
    MoodOption(value: 'triste', label: 'Triste', emoji: '🌧️'),
    MoodOption(value: 'ansioso', label: 'Ansioso', emoji: '🌊'),
    MoodOption(value: 'motivado', label: 'Motivado', emoji: '✨'),
    MoodOption(value: 'agradecido', label: 'Agradecido', emoji: '💛'),
  ];

  static String moodLabel(String? moodValue) {
    for (final option in moodOptions) {
      if (option.value == moodValue) {
        return option.label;
      }
    }
    return 'En calma';
  }

  static String genderLabel(String? value) {
    for (final option in genderOptions) {
      if (option.value == value) {
        return option.label;
      }
    }
    return 'No especificado';
  }

  static String breakupLabel(String? value) {
    for (final option in breakupTimeframeOptions) {
      if (option.value == value) {
        return option.label;
      }
    }
    return 'No especificado';
  }
}

class OptionItem {
  const OptionItem({required this.value, required this.label});

  final String value;
  final String label;
}

class MoodOption {
  const MoodOption({
    required this.value,
    required this.label,
    required this.emoji,
  });

  final String value;
  final String label;
  final String emoji;
}
