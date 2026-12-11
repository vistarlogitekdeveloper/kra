// Shared harness for the audit tests that drive the REAL quarterly KRA sheet.
//
// Modelled on test/features/reviews/quarterly_kra_sheet_rating_closed_test.dart:
// the sheet's data provider is overridden, the repository records writes, and
// the clock is fixed so rating windows resolve deterministically.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vistar_app/core/enums/kra_reviewer.dart';
import 'package:vistar_app/features/auth/data/repositories/auth_repository.dart';
import 'package:vistar_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_kra_row.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review_summary.dart';
import 'package:vistar_app/features/reviews/data/models/rating_window.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/data/models/row_score.dart';
import 'package:vistar_app/features/reviews/data/repositories/mock_monthly_review_repository.dart';
import 'package:vistar_app/features/reviews/presentation/providers/kra_reviewer_map_provider.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';
import 'package:vistar_app/features/reviews/presentation/screens/quarterly_kra_sheet_screen.dart';

/// IST wall-clock instant as UTC.
DateTime ist(int y, int m, int d, [int h = 0]) =>
    DateTime.utc(y, m, d, h).subtract(const Duration(hours: 5, minutes: 30));

/// 2 Oct 2026, noon IST — July..September 2026 have all ended.
final auditNow = ist(2026, 10, 2, 12);

const july = ReviewPeriod(2026, 7);
const august = ReviewPeriod(2026, 8);
const september = ReviewPeriod(2026, 9);
const auditMonths = [july, august, september];

/// Every rating stage of [month] open from the month's end until well after
/// [auditNow] — unless listed in [closedStages].
Map<ReviewStage, RatingWindow> openWindows(ReviewPeriod month,
    {Set<ReviewStage> closedStages = const {}}) {
  final n = month.next;
  return {
    for (final s in ReviewStage.values)
      if (s.isRatingStage)
        s: RatingWindow(
          source: RatingWindowSource.deadline,
          closed: closedStages.contains(s),
          opensAt: ist(n.year, n.month, 1),
          closesAt: ist(2026, 12, 31, 23),
        ),
  };
}

/// One KRA, assigned to the reporting manager, out of [maxScore].
MonthlyKraRow kra({
  String id = 'k1',
  String name = 'Safety of the Facility',
  double weight = 100,
  double maxScore = 10,
  KraReviewer reviewer = KraReviewer.reportingManager,
  double? self,
  bool selfNa = false,
  double? manager,
  int order = 1,
}) {
  var r = MonthlyKraRow(
    id: id,
    name: name,
    weightagePercent: weight,
    maxScore: maxScore,
    reviewerGroup: reviewer,
    displayOrder: order,
  );
  if (self != null || selfNa) {
    r = r.withStageScore(ReviewStage.selfRating, RowScore(value: self));
  }
  if (manager != null) {
    r = r.withStageScore(
        ReviewStage.reportingManagerRating, RowScore(value: manager));
  }
  return r;
}

MonthlyReview monthReview(
  ReviewPeriod month, {
  List<MonthlyKraRow>? rows,
  String employeeId = 'emp1',
  String? managerId = 'mgr1',
  ReviewStage currentStage = ReviewStage.reportingManagerRating,
  Set<ReviewStage> closedStages = const {},
}) =>
    MonthlyReview(
      id: 'r-${month.key}',
      employeeId: employeeId,
      employeeName: 'Asha',
      managerId: managerId,
      period: month,
      currentStage: currentStage,
      rows: rows ?? [kra(self: 5)],
      ratingWindows: openWindows(month, closedStages: closedStages),
    );

/// A save recorded by [RecordingRepository].
class RecordedSave {
  final String reviewId;
  final ReviewStage stage;
  final Map<String, RowScore> rowScores;
  RecordedSave(this.reviewId, this.stage, this.rowScores);
}

/// Accepts every score write and records it.
class RecordingRepository extends MockMonthlyReviewRepository {
  final List<RecordedSave> saves = [];
  final MonthlyReview Function(String id) lookup;
  RecordingRepository(this.lookup) : super(now: DateTime(2026, 10, 2));

  @override
  Future<MonthlyReview> saveStageScores(
    String reviewId,
    ReviewStage stage, {
    required Map<String, RowScore> rowScores,
  }) async {
    saves.add(RecordedSave(reviewId, stage, rowScores));
    return lookup(reviewId);
  }
}

class SignedOut implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

/// Handles returned by [pumpSheet].
class SheetHandles {
  final RecordingRepository repo;
  final int Function() listFetches;
  final ProviderContainer Function() container;
  SheetHandles(this.repo, this.listFetches, this.container);
}

/// Pumps the real [QuarterlyKraSheetScreen] for `emp1` as [scope].
Future<SheetHandles> pumpSheet(
  WidgetTester tester, {
  required ReviewScope scope,
  required List<MonthlyReview?> reviews,
  String employeeId = 'emp1',
}) async {
  tester.view.physicalSize = const Size(1400, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final byId = {for (final r in reviews.whereType<MonthlyReview>()) r.id: r};
  final repo = RecordingRepository((id) => byId[id]!);
  var listFetches = 0;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => AuthNotifier(SignedOut())),
      currentReviewScopeProvider.overrideWithValue(scope),
      monthlyReviewRepositoryProvider.overrideWithValue(repo),
      quarterlySheetProvider.overrideWith(
          (ref, args) async => (months: auditMonths, reviews: reviews)),
      // The month list behind the Reviews dashboard and the Performance
      // Incentive Sheet. Counted so a test can tell whether a save dropped it.
      monthlyReviewListProvider.overrideWith((ref, period) async {
        ref.keepAlive();
        listFetches++;
        return const <MonthlyReviewSummary>[];
      }),
      kraReviewerMapProvider.overrideWith((ref, employeeId) async => (
            byName: const <String, KraReviewer>{},
            byOrder: const <KraReviewer?>[],
          )),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, __) =>
              QuarterlyKraSheetScreen(employeeId: employeeId, clock: auditNow),
        ),
      ]),
    ),
  ));
  await settle(tester);
  expect(tester.takeException(), isNull);
  return SheetHandles(
    repo,
    () => listFetches,
    () => ProviderScope.containerOf(
        tester.element(find.byType(QuarterlyKraSheetScreen))),
  );
}

/// Lets any SnackBar timer run out so no timer outlives the test.
Future<void> drainSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await settle(tester);
}
