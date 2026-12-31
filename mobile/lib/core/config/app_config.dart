import 'package:flutter/foundation.dart';

/// Settings that are fixed when the application is built (`--dart-define-from-file`, see docs/MOBILE-SETUP.md).
/// None of them is secret: whoever has the application can read them.
abstract final class AppConfig {
  static const version = '1.0.0';

  /// 10.0.2.2 is the computer, seen from the Android emulator.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080/api/v1/');

  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const firebaseSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get hasFirebase => firebaseApiKey != '' && firebaseAppId != '' && firebaseSenderId != '' && firebaseProjectId != '';

  /// Passwords and tokens may only travel encrypted. Development builds may talk to this computer without HTTPS.
  static String? problem({String url = apiBaseUrl, bool release = kReleaseMode}) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || !url.endsWith('/')) return 'API_BASE_URL must be a complete address that ends with "/".';
    if (release && uri.scheme != 'https') return 'This build has no secure server address. API_BASE_URL must start with https.';
    return null;
  }
}
