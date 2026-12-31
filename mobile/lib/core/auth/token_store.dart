import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the token in the Android Keystore or the iOS Keychain, never in ordinary preferences.
class TokenStore {
  const TokenStore([this._storage = const FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device))]);

  static const _key = 'access_token';
  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      // The key of the phone was replaced, for example after a restore: sign in again
      await clear();
      return null;
    }
  }

  Future<void> write(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Exception {
      // Nothing readable is left either way
    }
  }
}
