import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../../domain/failure.dart';
import 'token_store.dart';

typedef Json = Map<String, Object?>;

/// Appels à l'API : jetons, renouvellement, délais et erreurs.
class ApiClient {
  ApiClient(
    this._base, {
    required this._store,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _http = client ?? http.Client();

  final Uri _base;
  final TokenStore _store;
  final http.Client _http;

  /// Large, pour les réseaux lents.
  final Duration timeout;

  /// Marge avant la fin du jeton, pour les horloges décalées.
  static const _margin = Duration(minutes: 1);

  Tokens? _tokens;
  Future<void>? _refreshing;

  /// Appelé quand la connexion n'est plus valable.
  void Function()? onSignedOut;

  Future<bool> restore() async => (_tokens = await _store.read()) != null;

  Future<void> signIn(Tokens tokens) async {
    _tokens = tokens;
    await _store.write(tokens);
  }

  Future<void> signOut() async {
    _tokens = null;
    await _store.write(null);
  }

  Future<Object?> get(String path) => _authorized('GET', path);
  Future<Object?> post(String path, [Json? body]) =>
      _authorized('POST', path, body);
  Future<Object?> put(String path, [Json? body]) =>
      _authorized('PUT', path, body);
  Future<Object?> patch(String path, Json body) =>
      _authorized('PATCH', path, body);
  Future<Object?> delete(String path) => _authorized('DELETE', path);

  /// Appel sans jeton, pour se connecter.
  Future<Object?> open(String path, Json body) => _send('POST', path, body);

  /// Envoie un fichier en multipart, avec des champs texte.
  Future<Object?> upload(
    String method,
    String path, {
    required String field,
    required Uint8List bytes,
    required String filename,
    required String contentType,
    Map<String, String> fields = const {},
  }) => uploadAll(
    method,
    path,
    files: [
      (field: field, bytes: bytes, filename: filename, type: contentType),
    ],
    fields: fields,
  );

  /// Envoie plusieurs fichiers en une requête.
  Future<Object?> uploadAll(
    String method,
    String path, {
    required List<
      ({String field, Uint8List bytes, String filename, String type})
    >
    files,
    Map<String, String> fields = const {},
  }) => _withToken((token) async {
    final request = http.MultipartRequest(method, _url(path))
      ..fields.addAll(fields)
      ..files.addAll([
        for (final file in files)
          http.MultipartFile.fromBytes(
            file.field,
            file.bytes,
            filename: file.filename,
            contentType: _mediaType(file.type),
          ),
      ]);
    return _decode(await _exchange(request, token, timeout * 3));
  });

  /// Télécharge un fichier : photo ou vocal.
  Future<Uint8List> download(String path) => _withToken((token) async {
    final response = await _exchange(
      http.Request('GET', _url(path)),
      token,
      timeout * 2,
    );
    if (response.statusCode < 300) return response.bodyBytes;
    _decode(response);
    throw const FailureException(Failure.unknown);
  });

  Future<Object?> _authorized(String method, String path, [Json? body]) =>
      _withToken((token) => _send(method, path, body, token));

  /// Ajoute le jeton, le renouvelle à temps, et réessaie une fois s'il a
  /// expiré entre-temps.
  Future<T> _withToken<T>(Future<T> Function(String token) send) async {
    var tokens = _tokens;
    if (tokens == null) throw const FailureException(Failure.signedOut);
    if (DateTime.now().isAfter(tokens.expiresAt.subtract(_margin))) {
      await _refresh(tokens);
    }
    tokens = _tokens;
    if (tokens == null) throw const FailureException(Failure.signedOut);
    try {
      return await send(tokens.access);
    } on FailureException catch (error) {
      if (error.failure != Failure.signedOut) rethrow;
      await _refresh(tokens);
      final renewed = _tokens;
      if (renewed == null) rethrow;
      return send(renewed.access);
    }
  }

  /// Un seul renouvellement à la fois : le jeton ne sert qu'une fois.
  Future<void> _refresh(Tokens used) {
    if (!identical(used, _tokens)) return Future.value();
    return _refreshing ??= _renew(used).whenComplete(() => _refreshing = null);
  }

  Future<void> _renew(Tokens used) async {
    try {
      final json = await _send('POST', 'auth/refresh', {
        'refreshToken': used.refresh,
      });
      await signIn(Tokens.fromJson(json! as Json));
    } on FailureException catch (error) {
      if (error.failure == Failure.signedOut) {
        await signOut();
        onSignedOut?.call();
      }
      rethrow;
    }
  }

  Uri _url(String path) => _base.resolve('v1/$path');

  Future<Object?> _send(
    String method,
    String path, [
    Json? body,
    String? token,
  ]) async {
    final request = http.Request(method, _url(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    return _decode(await _exchange(request, token, timeout));
  }

  Future<http.Response> _exchange(
    http.BaseRequest request,
    String? token,
    Duration limit,
  ) async {
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    try {
      return await http.Response.fromStream(await _http.send(request))
          .timeout(limit);
    } on Exception {
      // Coupure, délai dépassé, nom introuvable : même remède pour le membre.
      throw const FailureException(Failure.offline);
    }
  }

  Object? _decode(http.Response response) {
    final Object? json;
    try {
      final text = utf8.decode(response.bodyBytes);
      json = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      // Page d'un opérateur ou d'un relais, pas une réponse de l'API.
      throw const FailureException(Failure.offline);
    }
    if (response.statusCode < 300) return json;
    throw FailureException(
      _failureOf(response.statusCode, json is Json ? json['code'] : null),
    );
  }

  static Failure _failureOf(int status, Object? code) => switch (code) {
    'invalid_phone' => Failure.invalidPhone,
    'country_not_supported' => Failure.countryNotSupported,
    'invalid_code' => Failure.invalidCode,
    'too_many_requests' => Failure.tooManyRequests,
    'sms_unavailable' => Failure.smsUnavailable,
    'unauthorized' => Failure.signedOut,
    'profile_required' => Failure.profileRequired,
    'identity_required' => Failure.identityRequired,
    'too_many_exchanges' => Failure.tooManyExchanges,
    'already_extended' => Failure.alreadyExtended,
    'exchange_closed' => Failure.exchangeClosed,
    'invalid_media' => Failure.invalidMedia,
    'already_verified' => Failure.alreadyVerified,
    'suspended' => Failure.suspended,
    'phone_taken' => Failure.phoneTaken,
    'too_large' => Failure.invalidMedia,
    'photo_hidden' || 'not_found' => Failure.notFound,
    _ when status == 502 || status == 503 || status == 504 => Failure.offline,
    _ => Failure.unknown,
  };

  static MediaType _mediaType(String value) => MediaType.parse(value);
}
