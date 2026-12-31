import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/api_error.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review.dart';
import 'package:vistar_app/features/reviews/data/repositories/api_monthly_review_repository.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

/// How the quarterly sheet gets its three reviews: one request where the
/// server has GET /reviews/monthly/quarter, else the list and the review of
/// each month, the three months at the same time.
class _Server implements HttpClientAdapter {
  _Server({required this.quarter});

  /// The status of /quarter: 200, 404 (a server without it) or a failure.
  final int quarter;
  final List<String> asked = [];
  int _open = 0;
  int atOnce = 0;

  static Map<String, dynamic> review(int month) => {
        'id': 'rev-$month',
        'employeeId': 'emp1',
        'employeeName': 'Asha',
        'period': '2026-0$month',
        'currentStage': 'SELF_RATING',
        'rows': <Object>[],
      };

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body,
      Future<void>? cancel) async {
    asked.add(options.uri.toString());
    atOnce = ++_open > atOnce ? _open : atOnce;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    _open--;
    final q = options.uri.queryParameters;
    switch (options.uri.path) {
      case '/reviews/monthly/quarter' when quarter == 200:
        return _json(200, {
          'employeeId': q['employeeId'],
          // Not in order, and without September: found by month, not place.
          'months': [
            {
              'year': 2026,
              'month': 8,
              'review': {...review(8), 'projectLocation': 'Chakan'},
            },
            {'year': 2026, 'month': 7, 'review': review(7)},
            {'year': 2026, 'month': 9, 'review': null},
          ],
        });
      case '/reviews/monthly/quarter':
        return _json(quarter, null);
      case '/reviews/monthly':
        final month = int.parse(q['month']!);
        return _json(200, [
          {
            'id': 'rev-other',
            'employeeId': 'other',
            'year': 2026,
            'month': month,
          },
          if (month != 9)
            {
              'id': 'rev-$month',
              'employeeId': 'emp1',
              'year': 2026,
              'month': month,
              'projectLocation': 'Chakan',
            },
        ]);
      default:
        return _json(200, review(int.parse(options.uri.path.split('-').last)));
    }
  }

  static ResponseBody _json(int status, Object? data) =>
      ResponseBody.fromString(
          jsonEncode(status == 200
              ? {'success': true, 'data': data}
              : {
                  'success': false,
                  'error': {'code': 'X', 'message': 'no'},
                }),
          status,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          });

  @override
  void close({bool force = false}) {}
}

void main() {
  ProviderContainer signedIn(_Server server, {String userId = 'mgr1'}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = server;
    final c = ProviderContainer(overrides: [
      monthlyReviewRepositoryProvider
          .overrideWithValue(ApiMonthlyReviewRepository(dio: dio)),
      currentReviewScopeProvider.overrideWithValue(ReviewScope(
          userId: userId, userName: 'Manish', role: UserRole.manager)),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  Future<List<MonthlyReview?>> sheet(ProviderContainer c,
          {int month = 8}) async =>
      (await c.read(quarterlySheetProvider(
              (employeeId: 'emp1', anchor: ReviewPeriod(2026, month))).future))
          .reviews;

  test('one request, each review in its month', () async {
    final server = _Server(quarter: 200);
    final reviews = await sheet(signedIn(server));
    expect(server.asked, [
      'http://api.test/reviews/monthly/quarter?employeeId=emp1&year=2026&month=7',
    ]);
    expect(reviews.map((r) => r?.id), ['rev-7', 'rev-8', null]);
    expect(reviews[1]!.projectLocation, 'Chakan');
  });

  test('a server without it: the calls as before, the months at once',
      () async {
    final server = _Server(quarter: 404);
    final c = signedIn(server);
    final reviews = await sheet(c);
    expect(reviews.map((r) => r?.id), ['rev-7', 'rev-8', null]);
    expect(reviews[0]!.projectLocation, 'Chakan');
    expect(server.asked, hasLength(1 + 3 + 2));
    expect(server.asked.where((u) => u.contains('mine')), isEmpty);
    expect(server.atOnce, 3);

    // It is asked once, not for every sheet.
    await sheet(c, month: 1);
    expect(server.asked.where((u) => u.contains('quarter')), hasLength(1));
  });

  test('and your own sheet is still asked for as your own', () async {
    final server = _Server(quarter: 404);
    await sheet(signedIn(server, userId: 'emp1'));
    expect(server.asked.where((u) => u.contains('mine=true')), hasLength(3));
  });

  test('a failure is a failure, not a reason for more requests', () async {
    final server = _Server(quarter: 500);
    await expectLater(sheet(signedIn(server)), throwsA(isA<ApiError>()));
    expect(server.asked, hasLength(1));
  });
}
