// Audit: the My Team "rate" matrix (/manager/team/reviews/:id/rate), reached
// from the manager's review detail ("Start rating" / "Edit my rating").
//
// Its score cell is a free-text field. The server (reviews.service.js
// updateScores, the choke point for the matrix auto-save and both
// /manager/reviews/:id/manager-rate handlers) refuses a manager rating above
// the employee's self rating: 400 VALIDATION_ERROR "Manager rating X cannot
// exceed the employee's self rating of Y".
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/api_error.dart';
import 'package:vistar_app/core/constants/app_strings.dart';
import 'package:vistar_app/features/employee/data/models/enums.dart';
import 'package:vistar_app/features/manager/data/models/manager_rate_request.dart';
import 'package:vistar_app/features/manager/data/models/manager_rate_response.dart';
import 'package:vistar_app/features/manager/data/models/manager_review_detail.dart';
import 'package:vistar_app/features/manager/data/models/monthly_score.dart';
import 'package:vistar_app/features/manager/data/models/review_permissions.dart';
import 'package:vistar_app/features/manager/data/models/review_row.dart';
import 'package:vistar_app/features/manager/data/models/review_totals.dart';
import 'package:vistar_app/features/manager/data/repositories/manager_rate_repository.dart';
import 'package:vistar_app/features/manager/presentation/providers/manager_rate_providers.dart';
import 'package:vistar_app/features/manager/presentation/providers/manager_review_providers.dart';
import 'package:vistar_app/features/manager/presentation/screens/my_team/rate/widgets/score_cell.dart';

MonthlyScore cell({double? self = 5, double? manager}) => MonthlyScore(
      monthlyScoreId: 'cell-1',
      monthId: 'm-1',
      monthLabel: 'Jul',
      monthDate: DateTime(2026, 7, 1),
      selfRating: self,
      managerRating: manager,
    );

/// Pumps one [ScoreCell] (max 10) and returns every value it passed up.
Future<List<double?>> pumpCell(WidgetTester tester, MonthlyScore c) async {
  final emitted = <double?>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 240,
        child: ScoreCell(
          cell: c,
          maxScore: 10,
          onScoreChanged: emitted.add,
          onRemarkChanged: (_) {},
        ),
      ),
    ),
  ));
  return emitted;
}

Finder get scoreField => find.byType(TextField).first;

/// The 400 the server sends for a manager rating above self (BadRequestError →
/// code VALIDATION_ERROR, no details).
ApiError serverCeilingRefusal(String message) => ApiError.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 400,
          data: {
            'success': false,
            'error': {'code': 'VALIDATION_ERROR', 'message': message},
          },
        ),
      ),
    );

void main() {
  group('My Team score cell (self = 5 / 10)', () {
    testWidgets(
        'BUG: typing 8 when the employee self-rated 5 is accepted with no '
        'warning and handed to auto-save', (tester) async {
      final emitted = await pumpCell(tester, cell(self: 5));
      await tester.enterText(scoreField, '8');
      await tester.pump();

      expect(emitted.last, isNot(8.0),
          reason: 'a value above self must not reach the auto-save');
    });

    testWidgets(
        'BUG: the quick-set "10" chip sets 10 even though the employee '
        'self-rated 5', (tester) async {
      final emitted = await pumpCell(tester, cell(self: 5));
      await tester.tap(find.text('10'));
      await tester.pump();
      expect(emitted, isNot(contains(10.0)));
    });

    testWidgets('OK: a score above the KRA maximum is refused inline',
        (tester) async {
      final emitted = await pumpCell(tester, cell(self: null));
      await tester.enterText(scoreField, '11');
      await tester.pump();
      expect(emitted.last, isNull);
      expect(find.text(AppStrings.managerRateOutOfRange), findsOneWidget);
    });

    testWidgets('OK: a malformed number is refused and clears the stored value',
        (tester) async {
      final emitted = await pumpCell(tester, cell(self: null));
      await tester.enterText(scoreField, '8..');
      await tester.pump();
      expect(emitted.last, isNull);
      expect(find.text(AppStrings.managerRateOutOfRange), findsOneWidget);
    });

    testWidgets('OK: a minus sign and letters cannot be typed', (tester) async {
      await pumpCell(tester, cell(self: null));
      await tester.enterText(scoreField, '-5a');
      await tester.pump();
      final tf = tester.widget<TextField>(scoreField);
      expect(tf.controller!.text, '5');
    });
  });

  group('the server refusal reaching the manager', () {
    const serverText =
        "Manager rating 8 cannot exceed the employee's self rating of 5";

    test(
        'BUG: the server\'s "cannot exceed the self rating" sentence is '
        'replaced by the generic "information isn\'t valid" text', () {
      final e = serverCeilingRefusal(serverText);
      expect(e.combinedMessage, contains('self rating'),
          reason: 'got "${e.combinedMessage}"');
    });

    test(
        'BUG: VAL_MANAGER_CEILING details.rows (which KRA, which values) are '
        'dropped, so the sheet\'s snackbar never says which KRA is over', () {
      final e = ApiError.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 400,
          data: {
            'success': false,
            'error': {
              'code': 'VAL_MANAGER_CEILING',
              'message':
                  'Manager rating cannot exceed the employee self-rating.',
              'details': {
                'rows': [
                  {
                    'rowId': 'k1',
                    'message':
                        'Manager rating 8 exceeds the employee self-rating 5.',
                  },
                ],
              },
            },
          },
        ),
      ));
      expect(e.code, 'VAL_MANAGER_CEILING');
      expect(e.combinedMessage, contains('exceeds the employee self-rating 5'),
          reason: 'got "${e.combinedMessage}"');
    });

    test(
        'BUG: a failed auto-save of an above-self rating shows "Something '
        'went wrong" instead of the reason', () async {
      final repo = _RefusingRateRepository(serverCeilingRefusal(serverText));
      final c = ProviderContainer(overrides: [
        managerRateRepositoryProvider.overrideWithValue(repo),
        managerReviewDetailProvider('r1')
            .overrideWith((ref) async => _detail()),
      ]);
      addTearDown(c.dispose);
      final sub = c.listen(managerRateProvider, (_, __) {});
      addTearDown(sub.close);
      final n = c.read(managerRateProvider.notifier);
      await n.load('r1');
      n.setCellRating('cell-1', 8);
      await n.retryAutoSave();

      final err = c.read(managerRateProvider).autoSaveError;
      expect(repo.calls, 1);
      expect(err, isNot(AppStrings.errorGeneric),
          reason: 'the manager is never told the rating is above self');
    });
  });
}

ManagerReviewDetail _detail() => ManagerReviewDetail(
      id: 'r1',
      state: ReviewState.employeeSubmittedAll,
      employee: const ManagerReviewEmployee(
          id: 'e1', name: 'Asha', employeeCode: 'VLPL0001'),
      cycle: const ManagerReviewCycle(id: 'c1', name: 'Q2', months: []),
      rows: [
        ReviewRow(
          assignmentItemId: 'a1',
          name: 'Safety',
          weightage: 1,
          maxScore: 10,
          scoreSource: ScoreSource.manager,
          sortOrder: 0,
          monthlyScores: [cell(self: 5)],
        ),
      ],
      totals: const ReviewTotals(),
      permissions: const ReviewPermissions(canRate: true, canEdit: false),
    );

class _RefusingRateRepository implements ManagerRateRepository {
  final ApiError error;
  int calls = 0;
  _RefusingRateRepository(this.error);

  @override
  Future<int> autoSaveScores({
    required String reviewId,
    required ManagerRateRequest scores,
  }) async {
    calls++;
    throw error;
  }

  @override
  Future<ManagerRateResponse> submitRating({
    required String reviewId,
    required ManagerRateRequest request,
  }) async =>
      throw error;

  @override
  Future<ManagerRateResponse> updateRating({
    required String reviewId,
    required ManagerRateRequest request,
  }) async =>
      throw error;
}
