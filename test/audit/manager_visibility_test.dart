// Audit: what a plain MANAGER can reach and see in the app.
//
// Complaint: "some managers can see other employees' data that are not under
// him". These tests check the app's own part: route guards for typed/deep
// links, and whether the quarterly sheet shows anyone the role-scoped list did
// not return.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vistar_app/core/router/app_router.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review_summary.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/data/models/stage_status.dart';
import 'package:vistar_app/features/reviews/data/repositories/mock_monthly_review_repository.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

User manager({bool hasReports = true}) => User(
      id: 'mgr1',
      email: 'mgr@vistar.test',
      fullName: 'Manish',
      role: UserRole.manager,
      organizationId: 'org1',
      hasReports: hasReports,
    );

Future<String> landing(WidgetTester tester, User user, String location) async {
  final c = ProviderContainer();
  addTearDown(c.dispose);
  c.read(authStateProvider.notifier).hydrate(user);
  final router = c.read(routerProvider);
  addTearDown(router.dispose);
  await tester.pumpWidget(const SizedBox());
  final context = tester.element(find.byType(SizedBox));
  final matches = await router.configuration.redirect(
    context,
    router.configuration.findMatch(location),
    redirectHistory: <RouteMatchList>[],
  );
  expect(matches.isError, isFalse, reason: location);
  return matches.uri.toString();
}

/// The server's manager scope: the list holds only `rep1` (a direct report).
class _ReportsOnlyRepository extends MockMonthlyReviewRepository {
  final List<String> detailFetches = [];
  _ReportsOnlyRepository() : super(now: DateTime(2026, 10, 2));

  @override
  Future<List<MonthlyReviewSummary>> listMonthlyReviews({
    required int year,
    required int month,
    bool mine = false,
    UserRole? scopeRole,
    String? scopeEmployeeId,
    String? scopeManagerId,
    ReviewStage? currentStage,
  }) async =>
      [
        MonthlyReviewSummary(
          id: 'r-rep1-$month',
          employeeId: 'rep1',
          employeeName: 'Report One',
          employeeCode: 'E1',
          managerId: 'mgr1',
          year: year,
          month: month,
          monthLabel: '$month',
          currentStage: ReviewStage.selfRating,
          currentStageStatus: StageStatus.pending,
        ),
      ];

  @override
  Future<MonthlyReview> getReview(String id) async {
    detailFetches.add(id);
    return MonthlyReview(
      id: id,
      employeeId: 'rep1',
      employeeName: 'Report One',
      managerId: 'mgr1',
      period: const ReviewPeriod(2026, 7),
      currentStage: ReviewStage.selfRating,
    );
  }
}

void main() {
  group('a MANAGER typing or deep-linking a URL', () {
    final blocked = <String>[
      AppRoutes.hrHome,
      AppRoutes.hrEmployees,
      '/hr/employees/someone-else',
      '/hr/employees/someone-else/edit',
      AppRoutes.hrReviews,
      AppRoutes.hrReports,
      AppRoutes.hrAssign,
      AppRoutes.hrAuditLog,
      AppRoutes.hrReviewCompliance,
      AppRoutes.perfIncentiveSheet,
      AppRoutes.kraRatingReport,
    ];
    for (final loc in blocked) {
      testWidgets('OK: $loc bounces to the manager\'s own home',
          (tester) async {
        expect(await landing(tester, manager(), loc), AppRoutes.employeeHome);
      });
    }

    testWidgets('OK: My Team is reachable for a manager', (tester) async {
      expect(await landing(tester, manager(), AppRoutes.managerTeamList),
          AppRoutes.managerTeamList);
    });
  });

  group('the quarterly sheet for an employee who is not a report', () {
    test(
        'OK: /reviews/quarterly/<outsider> shows no review — the sheet only '
        'opens reviews the role-scoped list returned', () async {
      final repo = _ReportsOnlyRepository();
      final c = ProviderContainer(overrides: [
        monthlyReviewRepositoryProvider.overrideWithValue(repo),
        currentReviewScopeProvider.overrideWithValue(const ReviewScope(
            userId: 'mgr1', userName: 'Manish', role: UserRole.manager)),
      ]);
      addTearDown(c.dispose);
      final sheet = await c.read(quarterlySheetProvider((
        employeeId: 'outsider',
        anchor: const ReviewPeriod(2026, 7),
      )).future);
      expect(sheet.reviews, [null, null, null]);
      expect(repo.detailFetches, isEmpty);
    });
  });
}
