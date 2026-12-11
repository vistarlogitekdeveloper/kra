import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/presentation/screens/quarterly_kra_sheet_screen.dart';

// Production, Dec 2026: a KRA "Reviewed by HR" took HR 100% against a self
// rating of 90%, because only the reporting manager's cell was capped.
void main() {
  test('every rater after the employee is capped at the self score', () {
    for (final s in [
      ReviewStage.reportingManagerRating,
      ReviewStage.accountHrRating,
      ReviewStage.financeRating,
      ReviewStage.managementReview,
    ]) {
      expect(isCappedBySelf(s), isTrue, reason: s.name);
    }
  });

  test('the self-rating itself and the payout stages are not', () {
    for (final s in [
      ReviewStage.selfRating,
      ReviewStage.incentivePayout,
      ReviewStage.completed,
    ]) {
      expect(isCappedBySelf(s), isFalse, reason: s.name);
    }
  });
}
