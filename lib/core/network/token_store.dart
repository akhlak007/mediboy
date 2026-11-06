import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Token store for endpoints that are intentionally public.
///
/// Keeping public catalogue requests on a token-free client prevents an
/// expired account token from turning a valid banner or pharmacy response
/// into a transient 401.
class NoTokenStore implements TokenStore {
  const NoTokenStore();

  @override
  Future<void> clear() async {}

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String token) async {}
}

class SecureTokenStore implements TokenStore {
  static const _tokenKey = 'mediboy_auth_token';

  final FlutterSecureStorage _storage;

  const SecureTokenStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  @override
  Future<String?> read() => _storage.read(key: _tokenKey);

  @override
  Future<void> write(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _tokenKey);
}
