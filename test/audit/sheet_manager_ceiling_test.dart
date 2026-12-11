// Audit: the reporting manager's rating on the quarterly KRA sheet versus the
// employee's own self score for the same KRA and month.
//
// Server rule (monthly-reviews.service.js assertManagerCeiling): a
// REPORTING_MANAGER_RATING value may not exceed the stored SELF_RATING value;
// the comparison is `mgr > self` on the raw JSON number, and self is stored as
// numeric(7,4).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

import '_sheet_harness.dart';

const manager =
    ReviewScope(userId: 'mgr1', userName: 'Manish', role: UserRole.manager);

/// Opens the manager's rating sheet on the first empty manager cell, drags the
/// slider all the way right, and saves whatever the sheet allowed.
Future<void> rateAtSliderMax(WidgetTester tester) async {
  await tapVisible(tester, find.text('Rate').first);
  expect(find.byType(Slider), findsOneWidget,
      reason: 'the rating sheet should be open');
  await tester.drag(find.byType(Slider), const Offset(2000, 0));
  await settle(tester);
  await tapVisible(tester, find.textContaining('Save ').last);
}

void main() {
  testWidgets(
      'OK: a manager cannot drag their rating above a 50% self rating on the '
      'quarterly sheet', (tester) async {
    final h = await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july, rows: [kra(self: 5)]), // 5/10 = 50%
      null,
      null,
    ]);
    await rateAtSliderMax(tester);

    expect(h.repo.saves, hasLength(1));
    final sent = h.repo.saves.single;
    expect(sent.stage, ReviewStage.reportingManagerRating);
    expect(sent.rowScores['k1']!.value, lessThanOrEqualTo(5.0));
    await drainSnackBars(tester);
  });

  testWidgets(
      'OK: the 75/90/100% quick-set chips are disabled above a 50% self '
      'rating', (tester) async {
    final h = await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july, rows: [kra(self: 5)]),
      null,
      null,
    ]);
    await tapVisible(tester, find.text('Rate').first);
    await tester.tap(find.text('100%').last, warnIfMissed: false);
    await settle(tester);
    await tapVisible(tester, find.textContaining('Save ').last);
    expect(h.repo.saves.single.rowScores['k1']!.value,
        lessThanOrEqualTo(5.0));
    await drainSnackBars(tester);
  });

  testWidgets(
      'OK: a manager is offered no Rate cell while the employee has not '
      'self-rated and the self window is still open', (tester) async {
    final h = await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july, rows: [kra()]), // no self score
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
    expect(h.repo.saves, isEmpty);
  });

  testWidgets(
      'BUG: a manager who gives exactly the self score (17% = 1.7/10) sends '
      '1.7000000000000002, which the server rejects as above self',
      (tester) async {
    // 1.7 is what the server stores (numeric(7,4)) for a 17% self rating.
    final h = await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july, rows: [kra(self: 1.7)]),
      null,
      null,
    ]);
    await rateAtSliderMax(tester); // the cap: exactly the self score
    final sent = h.repo.saves.single.rowScores['k1']!.value!;
    expect(sent, lessThanOrEqualTo(1.7),
        reason: 'server compares `mgr > self` on the raw number and answers '
            '400 VAL_MANAGER_CEILING; sent $sent');
    await drainSnackBars(tester);
  });

  testWidgets(
      'OK: a manager is offered no Rate cell once the reporting-manager window '
      'is closed', (tester) async {
    await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july,
          rows: [kra(self: 6)],
          closedStages: {ReviewStage.reportingManagerRating}),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
  });

  testWidgets('OK: a manager is offered no Rate cell on a completed review',
      (tester) async {
    await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july,
          rows: [kra(self: 6)], currentStage: ReviewStage.completed),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
  });
}
