import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for secure credential storage so unit/widget tests can swap
/// an in-memory implementation without platform channels.
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

/// Encrypted storage backed by Android Keystore (AES-GCM + RSA-OAEP in
/// `flutter_secure_storage` v10), compatible with WorkManager & HomeWidget
/// background Dart isolates.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(migrateOnAlgorithmChange: true),
          );

  static const String _waqiTokenKey = 'aquarius_waqi_api_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    final value = await _storage.read(key: _waqiTokenKey);
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  @override
  Future<void> writeToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await deleteToken();
      return;
    }
    await _storage.write(key: _waqiTokenKey, value: trimmed);
  }

  @override
  Future<void> deleteToken() async {
    await _storage.delete(key: _waqiTokenKey);
  }
}
