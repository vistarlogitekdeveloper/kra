// Audit: can someone rate their OWN review beyond its self-rating?
//
// Server: assertNotOwnReview refuses every non-self stage on your own review
// ("You cannot rate, sign off or pay your own review."), and
// assertNotSelfManaged refuses a reporting-manager rating where
// manager_id == employee_id.
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/enums/kra_reviewer.dart';
import 'package:vistar_app/core/enums/review_flow.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

import '_sheet_harness.dart';

void main() {
  testWidgets(
      'BUG: on an administrators-only organisation, a MANAGEMENT user gets a '
      '"Rate" cell on their OWN sheet (the reporting-manager seat)',
      skip: true, // todo: batch 4 (smaller items)

      (tester) async {
    const me = ReviewScope(
      userId: 'emp1', // the sheet owner
      userName: 'Founder',
      role: UserRole.management,
      reviewFlow: ReviewFlow.adminOnly,
    );
    await pumpSheet(tester, scope: me, reviews: [
      monthReview(july,
          managerId: 'someone-else',
          rows: [kra(reviewer: KraReviewer.reportingManager)]),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
  });

  testWidgets(
      'OK: the same MANAGEMENT user does get "Rate" on someone else\'s sheet '
      '(control for the test above)', (tester) async {
    const me = ReviewScope(
      userId: 'boss1',
      userName: 'Founder',
      role: UserRole.management,
      reviewFlow: ReviewFlow.adminOnly,
    );
    await pumpSheet(tester, scope: me, reviews: [
      monthReview(july,
          managerId: 'someone-else',
          rows: [kra(reviewer: KraReviewer.reportingManager)]),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsOneWidget);
  });

  testWidgets(
      'BUG: an employee mapped as their own reporting manager gets a "Rate" '
      'cell for the manager rating of their own review',
      skip: true, // todo: batch 4 (smaller items)
      (tester) async {
    const me =
        ReviewScope(userId: 'emp1', userName: 'Asha', role: UserRole.manager);
    await pumpSheet(tester, scope: me, reviews: [
      monthReview(july,
          employeeId: 'emp1', managerId: 'emp1', rows: [kra(self: 6)]),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
  });

  testWidgets('OK: an HR admin gets no HR "Rate" cell on their own review',
      (tester) async {
    const me =
        ReviewScope(userId: 'emp1', userName: 'Hema', role: UserRole.hrAdmin);
    await pumpSheet(tester, scope: me, reviews: [
      monthReview(july,
          managerId: 'mgr1',
          currentStage: ReviewStage.accountHrRating,
          rows: [kra(reviewer: KraReviewer.hr, self: 6)]),
      null,
      null,
    ]);
    expect(find.text('Rate'), findsNothing);
  });
}
