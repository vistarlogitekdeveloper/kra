import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/secure_storage_service.dart';
import 'api_constants.dart';
import '../observability/app_logger.dart';

/// Global, app-level signal for "session is gone, force the user back to login".
///
/// `RefreshInterceptor` cannot itself touch Riverpod state (interceptors live
/// outside the provider tree), so when refresh fails irrecoverably it sets
/// this flag. `app_boot_provider` / `auth_providers.dart` listen on it and
/// flip auth state to AuthInitial, which in turn redirects via go_router.
class ForcedLogoutBus {
  ForcedLogoutBus._();
  static final ForcedLogoutBus instance = ForcedLogoutBus._();

  final ValueNotifier<int> _trigger = ValueNotifier<int>(0);
  ValueNotifier<int> get listenable => _trigger;

  void fire() => _trigger.value = _trigger.value + 1;
}

/// Refresh-token interceptor — concurrent-safe, recursion-safe.
///
/// 1. **Mutex pattern**: if many requests fail with 401 simultaneously,
///    only ONE refresh fires. The others await the same future.
/// 2. **Recursion-safe**: refresh uses a SEPARATE Dio instance with no
///    interceptors of its own — otherwise a 401 from /auth/refresh would
///    trigger another refresh, ad infinitum.
/// 3. **Code-aware**:
///       TOKEN_EXPIRED        → refresh + retry
///       TOKEN_INVALID        → forced logout, no retry
///       REFRESH_TOKEN_REUSE  → forced logout, no retry
///       refresh itself 401   → forced logout, no retry
/// 4. **A renewal the server did not answer is not a sign-out.** No network, a
///    5xx during a deploy or the page of a Wi-Fi portal says nothing about the
///    session: it is kept, the request fails as an ordinary network error, and
///    the next one tries the renewal again.
/// 5. **Tabs share a session.** A refresh token renews once, so this tab first
///    looks whether another one has renewed already and uses what it got.
class RefreshInterceptor extends Interceptor {
  final Dio _mainDio;
  final SecureStorageService _storage;

  // Process-wide mutex. Multiple AuthInterceptor or Dio instances would
  // share the same lock as long as the same RefreshInterceptor object is
  // attached, which is fine because we register one per Dio.
  Future<bool>? _refreshFuture;

  RefreshInterceptor({
    required Dio mainDio,
    required SecureStorageService storage,
  })  : _mainDio = mainDio,
        _storage = storage;

  /// Refresh the access token now if it's expired or about to expire
  /// (within 30 s). Called by [AuthInterceptor.onRequest] so outgoing
  /// requests carry a fresh token — without this, every request issued
  /// after the 15-minute access-token TTL would have to round-trip through
  /// a 401 first (which is what showed up as `AUTH_002 "Invalid or expired
  /// token"` in DevTools).
  ///
  /// Concurrent callers share the in-flight refresh via [_refreshFuture],
  /// so a burst of N requests after expiry triggers exactly one refresh.
  ///
  /// Returns `false` when the session is gone (proactive refresh was refused
  /// AND we just forced logout). The caller — `AuthInterceptor` — uses
  /// this signal to abort the outgoing request so a parade of 401s
  /// doesn't pile up while go_router redirects to `/login`. Returns
  /// `true` otherwise (token is fresh OR was successfully rotated).
  /// Throws a [DioException] when the server did not answer.
  Future<bool> ensureFreshAccessToken() async {
    final expiry = await _storage.readAccessTokenExpiry();
    if (expiry == null) return true; // unknown → let the reactive flow decide
    if (_isFresh(expiry)) return true;
    if (await _refreshOnce()) return true;
    // Refresh token itself is gone — boot the user to login now so we
    // don't burn one visible 401 per concurrent request.
    if (kDebugMode) {
      debugPrint(
        'RefreshInterceptor: proactive refresh refused — forcing logout',
      );
    }
    await _forceLogout();
    return false;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;

    // Only act on 401s.
    if (response?.statusCode != 401) {
      return handler.next(err);
    }

    // Don't try to refresh on /auth/login, /auth/refresh, or
    // /auth/logout — the first two skip auth entirely, and a 401 from
    // logout just means the session was already invalidated server-side.
    final path = err.requestOptions.path;
    if (ApiConstants.noRefreshOn401Endpoints.contains(path)) {
      return handler.next(err);
    }

    // Only refresh on TOKEN_EXPIRED. Anything else (TOKEN_INVALID,
    // REFRESH_TOKEN_REUSE, missing) is a hard logout.
    final code = _readBackendCode(response);
    if (code == 'TOKEN_INVALID' || code == 'REFRESH_TOKEN_REUSE') {
      await _forceLogout();
      return handler.next(err);
    }

    // If we've already retried this request once, don't loop.
    if (err.requestOptions.extra['_didRetry'] == true) {
      await _forceLogout();
      return handler.next(err);
    }

    // ── Mutex: share one in-flight refresh across concurrent callers ──
    final bool refreshOk;
    try {
      refreshOk = await _refreshOnce();
    } on DioException catch (e) {
      // Not `err`: a screen would show its 401 as "Your session has ended".
      return handler.next(e.copyWith(requestOptions: err.requestOptions));
    }

    if (!refreshOk) {
      await _forceLogout();
      return handler.next(err);
    }

    // Retry the original request with the new access token.
    try {
      final newToken = await _storage.readAccessToken();
      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer ${newToken ?? ''}'
        ..extra['_didRetry'] = true;

      final retryResponse = await _mainDio.fetch(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (e) {
      return handler.next(e);
    } catch (e, st) {
      return handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: e,
          stackTrace: st,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }

  /// Cleared by the refresh itself, not by those who wait for it: one of them
  /// could clear a newer one, and two at a time spend the same refresh token,
  /// which the server takes for theft.
  Future<bool> _refreshOnce() =>
      _refreshFuture ??= _doRefresh().whenComplete(() => _refreshFuture = null);

  static bool _isFresh(DateTime expiry) =>
      DateTime.now().isBefore(expiry.subtract(const Duration(seconds: 30)));

  /// A usable access token: the one another tab got meanwhile, or a new one.
  /// Returns and throws like [_renew].
  Future<bool> _doRefresh() async {
    if (await _otherTabRenewed()) return true;
    if (await _renew()) return true;
    // Refused. The other tab may have been quicker by a moment, with the same
    // refresh token: then its answer is in the storage by now.
    return _otherTabRenewed();
  }

  /// Whether another tab has stored a newer session with time left on it. One
  /// that has run out as well is taken over too, for its refresh token.
  Future<bool> _otherTabRenewed() async {
    if (!await _storage.adoptTokensOfOtherTab()) return false;
    final expiry = await _storage.readAccessTokenExpiry();
    return expiry != null && _isFresh(expiry);
  }

  /// Performs a refresh against /auth/refresh using a SEPARATE Dio.
  /// Returns true on success and false when the server refused it. Throws a
  /// [DioException] when there was no answer, or one that is not the API's.
  Future<bool> _renew() async {
    try {
      final refreshToken = await _storage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      // Plain Dio — no interceptors. Otherwise refresh-call failure would
      // re-enter this interceptor and recurse forever.
      final plainDio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: ApiConstants.connectTimeout,
          receiveTimeout: ApiConstants.receiveTimeout,
          sendTimeout: ApiConstants.sendTimeout,
          contentType: 'application/json',
          responseType: ResponseType.json,
        ),
      )..httpClientAdapter = _mainDio.httpClientAdapter;

      final response = await plainDio.post(
        ApiConstants.authRefresh,
        data: {'refreshToken': refreshToken},
      );

      final body = response.data;
      final data = body is Map && body[ApiConstants.envelopeSuccess] == true
          ? body[ApiConstants.envelopeData]
          : null;
      final accessToken = data is Map ? data['accessToken'] : null;
      final newRefreshToken = data is Map ? data['refreshToken'] : null;
      if (data is! Map ||
          accessToken is! String ||
          newRefreshToken is! String) {
        throw _noAnswer(response.requestOptions);
      }
      final expiresIn = (data['expiresIn'] as num?)?.toInt() ?? 900;

      await _storage.writeAuthBundle(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
        expiresInSeconds: expiresIn,
      );
      return true;
    } on DioException catch (e) {
      if (kDebugMode) {
        AppLog.w('auth.refresh', 'refresh failed (${e.type})');
      }
      final status = e.response?.statusCode;
      // The server refuses a dead refresh token, and a switched-off account,
      // with a 401. The API always answers in JSON; a proxy's page does not.
      if ((status == 401 || status == 403) && e.response?.data is Map) {
        return false;
      }
      // These two have their own wording. Any other reply is not about what
      // the user asked for, and must not read like it.
      if (status != null && status < 500 && status != 429) {
        throw _noAnswer(e.requestOptions);
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        AppLog.e('auth.refresh', 'refresh threw', error: e);
      }
      throw _noAnswer(RequestOptions(path: ApiConstants.authRefresh));
    }
  }

  static DioException _noAnswer(RequestOptions options) =>
      DioException.connectionError(
        requestOptions: options,
        reason: 'the token renewal got no answer from the API',
      );

  Future<void> _forceLogout() async {
    await _storage.clearAll();
    ForcedLogoutBus.instance.fire();
  }

  String? _readBackendCode(Response? response) {
    final body = response?.data;
    if (body is! Map) return null;
    final err = body[ApiConstants.envelopeError];
    if (err is! Map) return null;
    return err[ApiConstants.envelopeErrorCode] as String?;
  }
}
