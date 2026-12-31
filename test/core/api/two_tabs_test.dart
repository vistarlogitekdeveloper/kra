import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/dio_client.dart';
import 'package:vistar_app/core/api/jwt_claims.dart';
import 'package:vistar_app/core/storage/secure_storage_service.dart';

/// Two tabs of one browser: one storage, but each tab has its own memory. The
/// tab that renewed second used to send the refresh token the first had already
/// spent, and both ended up on the sign-in page.
///
/// The server: each refresh token renews once. Used again it is refused and
/// ends the session, unless [grace] (the servers that forgive a second tab).
class _Server implements HttpClientAdapter {
  _Server({this.grace = false});
  final bool grace;
  final Set<String> live = {};
  final Set<String> replaced = {};

  /// The refresh token of every renewal, in order.
  final List<String> renewals = [];

  /// Who each other request came from, by its token.
  final List<String?> askedAs = [];
  int _n = 0;

  Map<String, dynamic> pair(String user, {String org = 'o1'}) {
    _n++;
    final claims = base64Url
        .encode(utf8
            .encode(jsonEncode({'sub': user, 'organizationId': org, 'n': _n})))
        .replaceAll('=', '');
    final refresh = 'refresh-$user-$org-$_n';
    live.add(refresh);
    return {
      'accessToken': 'head.$claims.signature',
      'refreshToken': refresh,
      'expiresIn': 900,
    };
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    if (options.path != '/auth/refresh') {
      final bearer = options.headers['Authorization'] as String?;
      final claims = JwtClaims.decode(bearer?.replaceFirst('Bearer ', ''));
      askedAs.add('${claims?['sub']}@${claims?['organizationId']}');
      return _json(200, {'success': true, 'data': <String, dynamic>{}});
    }
    final token = (options.data as Map)['refreshToken'] as String;
    renewals.add(token);
    final spent = !live.contains(token);
    final forgiven = spent && grace && replaced.contains(token);
    if (spent && !forgiven) live.clear();
    if (!spent) {
      live.remove(token);
      replaced.add(token);
    }
    final [_, user, org, _] = token.split('-');
    final answer = spent && !forgiven
        ? _json(401, {
            'success': false,
            'error': {'code': 'AUTH_004', 'message': 'reuse'},
          })
        : _json(200, {'success': true, 'data': pair(user, org: org)});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return answer;
  }

  static ResponseBody _json(int status, Map<String, dynamic> body) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

/// A tab: reads the shared storage into a memory of its own.
Future<ProviderContainer> _tab(_Server server) async {
  final storage = SecureStorageService();
  await storage.hasSession();
  await storage.readAccessTokenExpiry();
  final c = ProviderContainer(
      overrides: [secureStorageProvider.overrideWithValue(storage)]);
  addTearDown(c.dispose);
  c.read(dioProvider).httpClientAdapter = server;
  return c;
}

/// Stores [pair] as another tab does. Expired unless [minutes] are left.
Future<void> _store(Map<String, dynamic> pair, {int minutes = -1}) =>
    SecureStorageService().writeAuthBundle(
      accessToken: pair['accessToken'] as String,
      refreshToken: pair['refreshToken'] as String,
      expiresInSeconds: minutes * 60,
    );

Future<bool> _ask(ProviderContainer tab) async {
  try {
    await tab.read(dioProvider).get<dynamic>('/employees');
    return true;
  } on DioException {
    return false;
  }
}

Future<String?> _saved() =>
    const FlutterSecureStorage().read(key: 'vistar.auth.refreshToken');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('the second tab uses the tokens the first one got', () async {
    final server = _Server();
    await _store(server.pair('u1'));
    final a = await _tab(server);
    final b = await _tab(server);
    expect(await _ask(a), isTrue);
    expect(await _ask(b), isTrue);
    expect(server.renewals, ['refresh-u1-o1-1']);
    expect(await _saved(), 'refresh-u1-o1-2');
    expect(server.askedAs, ['u1@o1', 'u1@o1']);
  });

  test('and renews with those when they have run out as well', () async {
    final server = _Server();
    await _store(server.pair('u1'));
    final b = await _tab(server);
    server.live.clear();
    await _store(server.pair('u1'));
    expect(await _ask(b), isTrue);
    expect(server.renewals, ['refresh-u1-o1-2']);
  });

  for (final grace in [true, false]) {
    test(
        'both at the same moment: both stay signed in '
        '(${grace ? 'new' : 'today\'s'} server)', () async {
      final server = _Server(grace: grace);
      await _store(server.pair('u1'));
      final a = await _tab(server);
      final b = await _tab(server);
      expect(await Future.wait([_ask(a), _ask(b)]), [true, true]);
      expect(server.renewals, ['refresh-u1-o1-1', 'refresh-u1-o1-1']);
      expect(await _saved(), isNotNull);
      expect(server.askedAs, ['u1@o1', 'u1@o1']);
    });
  }

  test('several requests of one tab still renew once', () async {
    final server = _Server();
    await _store(server.pair('u1'));
    final a = await _tab(server);
    final all = await Future.wait([for (var i = 0; i < 6; i++) _ask(a)]);
    expect(all, everyElement(isTrue));
    expect(server.renewals, hasLength(1));
  });

  test('somebody else signed in in the other tab: never on their tokens',
      () async {
    final server = _Server();
    await _store(server.pair('u1'));
    final b = await _tab(server);
    // Signing out ended u1's session; u2 signed in after them.
    server.live.clear();
    await _store(server.pair('u2'), minutes: 15);
    expect(await _ask(b), isFalse);
    expect(server.renewals, ['refresh-u1-o1-1']);
    expect(server.askedAs, isEmpty);
  });

  test('another organisation in the other tab: this one stays in its own',
      () async {
    final server = _Server();
    await _store(server.pair('u1'));
    final b = await _tab(server);
    await _store(server.pair('u1', org: 'o2'), minutes: 15);
    expect(await _ask(b), isTrue);
    expect(server.renewals, ['refresh-u1-o1-1']);
    expect(server.askedAs, ['u1@o1']);
  });
}
