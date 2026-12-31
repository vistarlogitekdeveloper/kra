import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/api_error.dart';
import 'package:vistar_app/core/api/dio_client.dart';
import 'package:vistar_app/core/storage/secure_storage_service.dart';
import 'package:vistar_app/features/auth/presentation/providers/app_boot_provider.dart';
import 'package:vistar_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:vistar_app/features/auth/presentation/screens/login_screen.dart';
import 'package:vistar_app/main.dart';

/// A renewal the server did not answer is not a sign-out: only its refusal is.
///
/// Answers POST /auth/refresh with the steps of [renewals], the last one for
/// ever: an int is that HTTP status, 'drop' a dropped connection, 'page' the
/// sign-in page of a Wi-Fi network instead of an answer, 'proxy' a 403 that is
/// not the API's. Any other request needs the newest access token, and is
/// dropped while [down].
class _Server implements HttpClientAdapter {
  _Server(this.renewals, {this.accessToken = 'access-1'});
  List<Object> renewals;
  String accessToken;
  bool down = false;
  int renewed = 0;

  /// The Authorization header of every other request that reached the server.
  final List<Object?> bearers = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    if (options.path != '/auth/refresh') {
      if (down) throw _dropped(options);
      final bearer = options.headers['Authorization'];
      bearers.add(bearer);
      return bearer == 'Bearer $accessToken'
          ? _json(200, {'success': true, 'data': _user})
          : _json(401, _refusal('TOKEN_EXPIRED'));
    }
    renewed++;
    // Long enough for the requests that need it to pile up.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final step = renewals.first;
    if (renewals.length > 1) renewals = renewals.sublist(1);
    if (step == 'drop') throw _dropped(options);
    if (step == 'page') {
      return ResponseBody.fromString('<html>Welcome to Plant Wi-Fi</html>', 200,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          });
    }
    if (step == 'proxy') {
      return ResponseBody.fromString('<html>403 Forbidden</html>', 403,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          });
    }
    if (step != 200) return _json(step as int, _refusal('TOKEN_INVALID'));
    accessToken = 'access-${renewed + 1}';
    return _json(200, {
      'success': true,
      'data': {
        'accessToken': accessToken,
        'refreshToken': 'refresh-${renewed + 1}',
        'expiresIn': 900,
      },
    });
  }

  static DioException _dropped(RequestOptions options) =>
      DioException.connectionError(
          requestOptions: options, reason: 'XMLHttpRequest onError');

  static Map<String, dynamic> _refusal(String code) => {
        'success': false,
        'error': {'code': code, 'message': 'no'},
      };

  static ResponseBody _json(int status, Map<String, dynamic> body) =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  void close({bool force = false}) {}
}

const _user = {
  'id': 'u1',
  'email': 'asha@example.test',
  'fullName': 'Asha',
  'role': 'EMPLOYEE',
  'organizationId': 'o1',
  'reviewFlow': 'STANDARD',
};

/// A saved session. [expired]: its access token ran out, as after a quarter of
/// an hour, so the next request needs a renewal first.
Future<ProviderContainer> _signedIn(_Server server,
    {bool expired = true}) async {
  FlutterSecureStorage.setMockInitialValues({});
  final storage = SecureStorageService();
  await storage.writeAuthBundle(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    expiresInSeconds: expired ? -60 : 900,
    userJson: _user,
  );
  final container = ProviderContainer(
      overrides: [secureStorageProvider.overrideWithValue(storage)]);
  addTearDown(container.dispose);
  container.read(dioProvider).httpClientAdapter = server;
  return container;
}

/// What a screen is told when its request fails; null when it did not.
Future<ApiError?> _ask(ProviderContainer c,
    [String path = '/employees']) async {
  try {
    await c.read(dioProvider).get<dynamic>(path);
    return null;
  } on DioException catch (e) {
    return ApiError.fromDioException(e);
  }
}

Future<String?> _saved() =>
    const FlutterSecureStorage().read(key: 'vistar.auth.refreshToken');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the renewal before a request', () {
    for (final (down, type) in [
      ('drop', ApiErrorType.network),
      ('page', ApiErrorType.network),
      ('proxy', ApiErrorType.network),
      (500, ApiErrorType.server),
      (502, ApiErrorType.server),
      (429, ApiErrorType.rateLimited),
    ]) {
      test('without an answer ($down) fails the request, not the session',
          () async {
        final server = _Server([down, 200]);
        final c = await _signedIn(server);
        await c.read(appBootProvider.future);
        await pumpEventQueue();
        await Future<void>.delayed(const Duration(milliseconds: 40));
        server.renewals = [down, 200];

        final error = await _ask(c);
        expect(error?.type, type);
        expect(await _saved(), 'refresh-1');
        expect(c.read(authStateProvider), isA<AuthAuthenticated>());
        expect(server.bearers, isEmpty,
            reason: 'nothing is sent with an expired token, or without one');

        expect(await _ask(c), isNull, reason: 'the next request renews again');
        expect(await _saved(), isNot('refresh-1'));
        expect(c.read(authStateProvider), isA<AuthAuthenticated>());
      });
    }

    for (final refusal in [401, 403]) {
      test('refused ($refusal) signs out', () async {
        final server = _Server([refusal]);
        final c = await _signedIn(server);
        await c.read(appBootProvider.future);
        await _ask(c);
        expect(await _saved(), isNull);
        expect(c.read(authStateProvider), isA<AuthInitial>());
        expect(server.bearers, isEmpty);
      });
    }

    test('is one for all who wait, and they all hear the same', () async {
      final server = _Server(['drop', 200]);
      final c = await _signedIn(server);
      final failed = await Future.wait([for (var i = 0; i < 5; i++) _ask(c)]);
      expect(failed.map((e) => e?.type), everyElement(ApiErrorType.network));
      expect(server.renewed, 1);
      final fine = await Future.wait([for (var i = 0; i < 5; i++) _ask(c)]);
      expect(fine, everyElement(isNull));
      expect(server.renewed, 2);
    });
  });

  group('the renewal after a 401', () {
    test('without an answer: a network error, not "session has ended"',
        () async {
      final server = _Server(['drop', 200], accessToken: 'newer');
      final c = await _signedIn(server, expired: false);
      final failed = await Future.wait([for (var i = 0; i < 5; i++) _ask(c)]);
      expect(failed.map((e) => e?.type), everyElement(ApiErrorType.network));
      expect(server.renewed, 1);
      expect(await _saved(), 'refresh-1');
      expect(await _ask(c), isNull);
      expect(server.renewed, 2);
    });

    test('refused signs out', () async {
      final server = _Server([401], accessToken: 'newer');
      final c = await _signedIn(server, expired: false);
      c.read(authStateProvider.notifier);
      expect((await _ask(c))?.type, ApiErrorType.tokenExpired);
      expect(await _saved(), isNull);
    });
  });

  testWidgets('opened without a network it is the app, not the sign-in page',
      (t) async {
    final server = _Server(['drop'])..down = true;
    late ProviderContainer c;
    await t.runAsync(() async => c = await _signedIn(server));
    await t.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: const VistarApp(),
    ));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(server.renewed, greaterThan(0));
    expect(c.read(authStateProvider), isA<AuthAuthenticated>());
    expect(find.byType(LoginScreen), findsNothing);
    expect(await _saved(), 'refresh-1');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
  });
}
