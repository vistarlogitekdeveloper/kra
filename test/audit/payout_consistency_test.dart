// Audit: scores and money computed by the different screens.
//
// Rule (MonthlyReview.finalPctForRow / finalScorePct, and the sheet's
// QuarterPayout): final = management scores over every KRA, an unrated KRA
// counts 0, a management N/A drops out; the incentive is CALCULATED PER MONTH
// and PAID PER QUARTER — Σ month eligible × month final.
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/features/reviews/data/models/incentive_snapshot.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_kra_row.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review_summary.dart';
import 'package:vistar_app/features/reviews/data/models/performance_incentive_row.dart';
import 'package:vistar_app/features/reviews/data/models/quarter_payout.dart';
import 'package:vistar_app/features/reviews/data/models/quarterly_review_summary.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/data/models/row_score.dart';

MonthlyKraRow row(String id, double weight,
    {double? mgmt, bool mgmtNa = false}) {
  var r = MonthlyKraRow(
      id: id, name: 'KRA $id', weightagePercent: weight, maxScore: 10);
  if (mgmt != null || mgmtNa) {
    r = r.withStageScore(ReviewStage.managementReview, RowScore(value: mgmt));
  }
  return r;
}

MonthlyReview month(int m, double eligible, double mgmtOutOf10) =>
    MonthlyReview(
      id: 'r-$m',
      employeeId: 'emp1',
      employeeName: 'Asha',
      employeeCode: 'VLPL0001',
      managerId: 'mgr1',
      period: ReviewPeriod(2026, m),
      currentStage: ReviewStage.incentivePayout,
      incentive: IncentiveSnapshot(eligibleAmount: eligible),
      rows: [row('k1', 100, mgmt: mgmtOutOf10)],
    );

void main() {
  group('final score rule', () {
    test('OK: an unrated KRA counts 0 and a management N/A drops out', () {
      final r = MonthlyReview(
        id: 'r1',
        employeeId: 'emp1',
        employeeName: 'Asha',
        period: const ReviewPeriod(2026, 7),
        currentStage: ReviewStage.managementReview,
        rows: [
          row('a', 50, mgmt: 8), // 80%
          row('b', 25), // unrated -> 0
          row('c', 25, mgmtNa: true), // N/A -> excluded
        ],
      );
      // (80*50 + 0*25) / 75 = 53.33
      expect(r.finalScorePct, closeTo(53.333, 0.01));
    });
  });

  group('quarter money when the monthly incentive changes mid-quarter', () {
    // July 10,000 at 50%; August and September 12,000 at 100%.
    final reviews = [
      month(7, 10000, 5),
      month(8, 12000, 10),
      month(9, 12000, 10)
    ];
    final summaries = [
      for (final r in reviews) MonthlyReviewSummary.fromReview(r)
    ];
    final sheetAmount =
        QuarterPayout.fromReviews(reviews, now: DateTime(2026, 10, 15)).amount;

    test('OK: the KRA sheet pays Σ month eligible × month final = 29,000', () {
      expect(sheetAmount, closeTo(29000, 0.01));
    });

    test(
        'BUG: the Performance Incentive Sheet shows 30,000 payable for the '
        'same quarter the KRA sheet pays 29,000',
        skip: true, // todo: batch 3 (money)
        () {
      final pis = PerformanceIncentiveRow.build(
          srNo: 1, employeeId: 'emp1', months: summaries);
      expect(pis.payableIncentive, closeTo(sheetAmount, 0.01));
    });

    test(
        'BUG: the quarterly Review Dashboard shows 30,000 payable for the '
        'same quarter the KRA sheet pays 29,000',
        skip: true, // todo: batch 3 (money)
        () {
      final q =
          QuarterlyReviewSummary.build(employeeId: 'emp1', months: summaries);
      expect(q.payableIncentive, closeTo(sheetAmount, 0.01));
    });

    test('OK: all three agree while the incentive does not change', () {
      final flat = [
        month(7, 12000, 5),
        month(8, 12000, 10),
        month(9, 12000, 10)
      ];
      final s = [for (final r in flat) MonthlyReviewSummary.fromReview(r)];
      final sheet =
          QuarterPayout.fromReviews(flat, now: DateTime(2026, 10, 15)).amount;
      expect(
          PerformanceIncentiveRow.build(srNo: 1, employeeId: 'emp1', months: s)
              .payableIncentive,
          closeTo(sheet, 0.01));
    });
  });
}
