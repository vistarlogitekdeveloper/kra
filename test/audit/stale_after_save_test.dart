// Audit: after a rating is saved on the quarterly KRA sheet, do the other
// review surfaces (the Reviews dashboard and the Performance Incentive Sheet,
// both fed by the keep-alive monthlyReviewListProvider) pick it up?
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

import '_sheet_harness.dart';

void main() {
  testWidgets(
      'BUG: a manager saves a KRA rating on the sheet, goes back to the '
      'Reviews dashboard, and still sees the old score (month list not '
      'refreshed)',
      skip: true, // todo: batch 4 (smaller items)
      (tester) async {
    const manager =
        ReviewScope(userId: 'mgr1', userName: 'Manish', role: UserRole.manager);
    final h = await pumpSheet(tester, scope: manager, reviews: [
      monthReview(july, rows: [kra(self: 6)]),
      null,
      null,
    ]);
    // The dashboard had loaded July before the sheet was opened.
    await h.container().read(monthlyReviewListProvider(july).future);
    expect(h.listFetches(), 1);

    await tapVisible(tester, find.text('Rate').first);
    await tapVisible(tester, find.text('50%').last);
    await tapVisible(tester, find.textContaining('Save ').last);
    expect(h.repo.saves, hasLength(1), reason: 'the rating was saved');

    await h.container().read(monthlyReviewListProvider(july).future);
    expect(h.listFetches(), 2,
        reason: 'the cached month list must be dropped after a score write');
    await drainSnackBars(tester);
  });
}
