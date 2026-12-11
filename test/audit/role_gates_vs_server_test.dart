// Audit: buttons and rating cells the app offers a role versus what the server
// accepts.
//
// Server (vistar_CRM main, src/modules/kra/dist/features/monthly-reviews/
// monthly-reviews.service.js ACTOR_ROLES, checked through canActOnStage with
// the caller's role + granted roles; SUPER_ADMIN implies every role):
//   ACCOUNT_HR_RATING: HR_ADMIN, HR
//   FINANCE_RATING:    FINANCE
//   MANAGEMENT_REVIEW: MANAGEMENT
//   INCENTIVE_PAYOUT:  FINANCE, HR_ADMIN
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/enums/kra_reviewer.dart';
import 'package:vistar_app/core/enums/review_flow.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/reviews/data/models/review_flow.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';

import '_sheet_harness.dart';

/// What the server lets a caller holding exactly [role] do, per stage.
const serverActors = <ReviewStage, Set<UserRole>>{
  ReviewStage.accountHrRating: {UserRole.hrAdmin, UserRole.hr},
  ReviewStage.financeRating: {UserRole.finance},
  ReviewStage.managementReview: {UserRole.management},
  ReviewStage.incentivePayout: {UserRole.finance, UserRole.hrAdmin},
};

bool serverAllows(ReviewStage stage, UserRole role) =>
    role == UserRole.superAdmin || serverActors[stage]!.contains(role);

const hrAdmin =
    ReviewScope(userId: 'hra1', userName: 'Hema', role: UserRole.hrAdmin);

void main() {
  group('stage actors, standard flow, single-role users', () {
    for (final stage in serverActors.keys) {
      for (final role in UserRole.values) {
        final app = canActOnStage(stage, ReviewFlow.standard, {role});
        final server = serverAllows(stage, role);
        if (app == server) continue;
        test(
            'BUG: the app ${app ? "offers" : "hides"} ${stage.name} to '
            '${role.name} but the server ${server ? "accepts" : "refuses"} it',
            skip:
                true, // todo: batch 4 (app gates; management part is on feat/management-only)

            () {
          expect(app, server);
        });
      }
    }

    test('OK: incentive payout actors match the server', () {
      for (final role in UserRole.values) {
        expect(
            canActOnStage(
                ReviewStage.incentivePayout, ReviewFlow.standard, {role}),
            serverAllows(ReviewStage.incentivePayout, role),
            reason: role.name);
      }
    });

    test('OK: the HR rating actors match the server', () {
      for (final role in UserRole.values) {
        expect(
            canActOnStage(
                ReviewStage.accountHrRating, ReviewFlow.standard, {role}),
            serverAllows(ReviewStage.accountHrRating, role),
            reason: role.name);
      }
    });
  });

  group('the quarterly sheet as an HR_ADMIN (no MANAGEMENT role)', () {
    testWidgets(
        'BUG: an HR admin is offered "Save & Lock" for the management review, '
        'which the server refuses (MANAGEMENT only)',
        skip:
            true, // todo: batch 4 (app gates; management part is on feat/management-only)
        (tester) async {
      await pumpSheet(tester, scope: hrAdmin, reviews: [
        monthReview(july,
            currentStage: ReviewStage.managementReview,
            rows: [kra(self: 6, manager: 5)]),
        null,
        null,
      ]);
      expect(find.text('Save & Lock'), findsNothing);
    });

    testWidgets(
        'BUG: an HR admin is offered "Rate" on an Accounts-assigned KRA, which '
        'the server refuses (FINANCE only)',
        skip:
            true, // todo: batch 4 (app gates; management part is on feat/management-only)
        (tester) async {
      await pumpSheet(tester, scope: hrAdmin, reviews: [
        monthReview(july, rows: [
          kra(reviewer: KraReviewer.accounts, self: 6),
        ]),
        null,
        null,
      ]);
      expect(find.text('Rate'), findsNothing);
    });
  });
}
