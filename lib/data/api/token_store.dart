import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Jetons de connexion du membre.
class Tokens {
  const Tokens({
    required this.access,
    required this.refresh,
    required this.expiresAt,
  });

  factory Tokens.fromJson(Map<String, Object?> json) => Tokens(
    access: json['accessToken']! as String,
    refresh: json['refreshToken']! as String,
    expiresAt: DateTime.fromMillisecondsSinceEpoch(
      (json['expiresAt']! as num).toInt() * 1000,
    ),
  );

  final String access;
  final String refresh;
  final DateTime expiresAt;

  Map<String, Object?> toJson() => {
    'accessToken': access,
    'refreshToken': refresh,
    'expiresAt': expiresAt.millisecondsSinceEpoch ~/ 1000,
  };
}

/// Conserve les jetons entre deux ouvertures de l'app.
abstract interface class TokenStore {
  Future<Tokens?> read();

  /// Efface les jetons si [tokens] est nul.
  Future<void> write(Tokens? tokens);
}

/// Coffre chiffré du téléphone : Keystore sur Android, Keychain sur iOS.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore();

  static const _key = 'warugal.tokens';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<Tokens?> read() async {
    try {
      final text = await _storage.read(key: _key);
      if (text == null) return null;
      return Tokens.fromJson(jsonDecode(text) as Map<String, Object?>);
    } on Exception {
      // Coffre illisible, après une restauration du téléphone par exemple :
      // le membre se reconnecte, et l'app ne reste pas bloquée.
      return null;
    }
  }

  @override
  Future<void> write(Tokens? tokens) => tokens == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
}

class MemoryTokenStore implements TokenStore {
  Tokens? _tokens;

  @override
  Future<Tokens?> read() async => _tokens;

  @override
  Future<void> write(Tokens? tokens) async => _tokens = tokens;
}
