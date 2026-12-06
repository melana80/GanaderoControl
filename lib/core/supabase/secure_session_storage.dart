import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<bool> containsKey(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<bool> containsKey(String key) => _storage.containsKey(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Stores the Supabase session using the platform's encrypted secure storage.
class SecureSupabaseLocalStorage extends LocalStorage {
  SecureSupabaseLocalStorage(this._storage);

  static const _sessionKey = 'ganadero_control.supabase.auth_session';

  final SecureKeyValueStore _storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(_sessionKey);

  @override
  Future<String?> accessToken() => _storage.read(_sessionKey);

  @override
  Future<void> removePersistedSession() => _storage.delete(_sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(_sessionKey, persistSessionString);
}
