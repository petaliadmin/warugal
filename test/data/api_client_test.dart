import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:warugal/data/api/api_client.dart';
import 'package:warugal/data/api/token_store.dart';
import 'package:warugal/domain/failure.dart';

Tokens tokens(String name, {Duration valid = const Duration(hours: 1)}) =>
    Tokens(
      access: 'access-$name',
      refresh: 'refresh-$name',
      expiresAt: DateTime.now().add(valid),
    );

http.Response answer(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<String> calls;
  late MemoryTokenStore store;

  ApiClient client(FutureOr<http.Response> Function(http.Request) handler) {
    calls = [];
    store = MemoryTokenStore();
    return ApiClient(
      Uri.parse('https://api.test/base/'),
      store: store,
      client: MockClient((request) async {
        calls.add(
          '${request.method} ${request.url.path} '
                  '${request.headers['authorization'] ?? ''}'
              .trim(),
        );
        return handler(request);
      }),
    );
  }

  Matcher fails(Failure failure) => throwsA(
    isA<FailureException>().having((e) => e.failure, 'failure', failure),
  );

  test('ajoute le jeton et lit les accents', () async {
    final api = client((_) => answer({'firstName': 'Aïssatou'}));
    await api.signIn(tokens('a'));
    expect(await api.get('me'), {'firstName': 'Aïssatou'});
    expect(calls, ['GET /base/v1/me Bearer access-a']);
  });

  test('un jeton expiré est renouvelé une fois pour tous', () async {
    final api = client((request) {
      if (request.url.path.endsWith('auth/refresh')) {
        expect(jsonDecode(request.body), {'refreshToken': 'refresh-a'});
        return answer(tokens('b').toJson());
      }
      return answer({});
    });
    await api.signIn(tokens('a', valid: Duration.zero));
    await Future.wait([api.get('me'), api.get('exchanges')]);
    expect(calls.where((c) => c.contains('refresh')), hasLength(1));
    expect(calls.last, endsWith('Bearer access-b'));
    expect((await store.read())!.refresh, 'refresh-b');
  });

  test('un jeton refusé est renouvelé puis l’appel recommence', () async {
    final api = client((request) {
      if (request.url.path.endsWith('auth/refresh')) {
        return answer(tokens('b').toJson());
      }
      return request.headers['authorization'] == 'Bearer access-b'
          ? answer({'ok': true})
          : answer({'code': 'unauthorized'}, 401);
    });
    await api.signIn(tokens('a'));
    expect(await api.get('me'), {'ok': true});
  });

  test('une connexion révoquée déconnecte le membre', () async {
    final api = client((_) => answer({'code': 'unauthorized'}, 401));
    var signedOut = 0;
    api.onSignedOut = () => signedOut++;
    await api.signIn(tokens('a'));
    await expectLater(api.get('me'), fails(Failure.signedOut));
    expect(signedOut, 1);
    expect(await store.read(), isNull);
  });

  test('sans réseau, le membre reste connecté', () async {
    final api = client((_) => throw http.ClientException('coupure'));
    await api.signIn(tokens('a', valid: Duration.zero));
    await expectLater(api.get('me'), fails(Failure.offline));
    expect(await store.read(), isNotNull);
  });

  test('la page d’un opérateur n’est pas prise pour une réponse', () async {
    final api = client((_) => http.Response('<html>Rechargez</html>', 200));
    await api.signIn(tokens('a'));
    await expectLater(api.get('me'), fails(Failure.offline));
  });

  test('les codes d’erreur sont traduits', () async {
    for (final (code, status, failure) in [
      ('invalid_code', 422, Failure.invalidCode),
      ('too_many_requests', 429, Failure.tooManyRequests),
      ('nouveau_code', 400, Failure.unknown),
    ]) {
      final api = client((_) => answer({'code': code}, status));
      await expectLater(api.open('auth/verify', {}), fails(failure));
    }
  });
}
