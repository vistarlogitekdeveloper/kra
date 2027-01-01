import '../../../auth/data/models/user.dart';
import '../models/monthly_review.dart';
import '../models/monthly_review_summary.dart';
import '../models/review_stage.dart';
import '../models/row_score.dart';

/// Contract the presentation layer binds to. The only implementation
/// today is [MockMonthlyReviewRepository] (in-memory seed data), used
/// until a monthly-review backend ships; a future `ApiMonthlyReview
/// Repository` would implement the same surface against `/reviews/monthly`.
abstract class MonthlyReviewRepository {
  /// Lists review summaries for a specific ([year], [month]).
  ///
  /// Scope filters narrow to what a dashboard needs:
  ///   * [mine] — force the caller's OWN review, regardless of role. The
  ///     backend otherwise scopes the list by JWT (a manager gets their direct
  ///     reports), so the "My KRA / self-rating" sheet MUST pass `mine: true`
  ///     or a manager sees their reports instead of their own review. Works
  ///     for every role; a plain employee already only ever sees their own.
  ///     Prefer this over [scopeEmployeeId], which the backend ignores for
  ///     managers.
  ///   * [scopeEmployeeId] — one employee (their own home)
  ///   * [scopeManagerId] — a manager's direct reports
  ///   * [scopeRole] — informational (whose lens we filter through)
  ///   * [currentStage] — only reviews sitting on a specific stage
  ///     (e.g. the payout screen wants only [ReviewStage.incentivePayout])
  Future<List<MonthlyReviewSummary>> listMonthlyReviews({
    required int year,
    required int month,
    bool mine = false,
    UserRole? scopeRole,
    String? scopeEmployeeId,
    String? scopeManagerId,
    ReviewStage? currentStage,
  });

  /// Full [MonthlyReview] for [id] — rows and stage records populated.
  Future<MonthlyReview> getReview(String id);

  /// One employee's review in each of [months], null where the caller has none
  /// to see: what the quarterly sheet shows.
  ///
  /// Finds each month's review in that month's list, so it opens only what the
  /// list shows this caller, and reads the months at the same time. [mine] and
  /// [scopeRole] are those of [listMonthlyReviews].
  Future<List<MonthlyReview?>> getMonths(
    String employeeId,
    List<ReviewPeriod> months, {
    bool mine = false,
    UserRole? scopeRole,
  }) =>
      Future.wait([
        for (final period in months)
          () async {
            final list = await listMonthlyReviews(
              year: period.year,
              month: period.month,
              mine: mine,
              scopeRole: scopeRole,
            );
            for (final summary in list) {
              if (summary.employeeId != employeeId) continue;
              final full = await getReview(summary.id);
              // The employee's project location rides on the LIST payload but
              // not on the detail one (the backend's findHeader joins no
              // project_locations), so the sheet header would never see it.
              // Carry it across, and leave it null when neither source knows,
              // so the header omits the field instead of asserting "not
              // assigned".
              return full.projectLocation != null
                  ? full
                  : full.copyWith(projectLocation: summary.projectLocation);
            }
            return null;
          }(),
      ]);

  /// Submits [stage] on [reviewId]. Payload varies by stage:
  ///   * Rating stages — [rowScores] maps row id → the actor's score.
  ///   * Management review — [approved] `true` advances, `false` returns
  ///     the review to the reporting manager; [comment] explains a return.
  ///   * Incentive payout — use [markPaid] instead.
  ///
  /// Rejects the submit if [stage] != the review's `currentStage`.
  Future<MonthlyReview> submitStage(
    String reviewId,
    ReviewStage stage, {
    Map<String, RowScore>? rowScores,
    bool? approved,
    String? comment,
    required String actorId,
    required String actorName,
  });

  /// Marks payout on [reviewId] paid and advances to
  /// [ReviewStage.completed].
  ///
  /// The PRIMITIVE, not the action a user takes. The incentive is calculated
  /// per month and paid per quarter, so the app settles quarters —
  /// see [markQuarterPaid]. This stays because the server's unit is still the
  /// month and the quarter is built out of it.
  Future<MonthlyReview> markPaid(
    String reviewId, {
    required String actorId,
    required String actorName,
  });

  /// Settles a whole quarter: every id in [reviewIds] is marked paid together
  /// or none is.
  ///
  /// One call rather than a loop over [markPaid] on purpose. Three separate
  /// calls can leave a quarter half settled when the third is refused — and a
  /// refusal is the normal case, since a month that is still running or not
  /// signed off blocks the quarter. The server runs the per-month gates on
  /// every id first and writes them in one transaction.
  ///
  /// Pass only the months that are not already paid; already-paid ones are
  /// skipped server-side so a part-settled quarter can still be completed.
  Future<void> markQuarterPaid(
    List<String> reviewIds, {
    required String actorId,
    required String actorName,
  });

  /// Sets/overwrites the per-row scores for [stage] on [reviewId] **without**
  /// advancing the pipeline. Used by the quarterly KRA sheet, where the
  /// employee (self) and reporting manager edit scores directly across the
  /// three months of a quarter rather than through the staged submit flow.
  Future<MonthlyReview> saveStageScores(
    String reviewId,
    ReviewStage stage, {
    required Map<String, RowScore> rowScores,
  });

  /// Commits (locks) the management review on [reviewId]: the incentive is
  /// fixed to the current management scores and the Management column becomes
  /// read-only until [unlockManagement] reopens it. Management-tier only.
  Future<MonthlyReview> lockManagement(String reviewId);

  /// Reopens a locked management review so its scores can be revised + re-locked.
  Future<MonthlyReview> unlockManagement(String reviewId);

  /// Fetches one row's stored proof attachment on demand.
  ///
  /// The bytes are deliberately NOT carried on the review payload (a sheet
  /// pulls 3 reviews x N rows), so a viewer asks for exactly the one they want
  /// to open. The backend gates this with the same rule as reading the review
  /// itself, so the employee, their reporting manager — whatever that manager's
  /// role — and org-wide/management roles can all fetch it. Returns null when
  /// the row has no attachment.
  Future<ProofFileDownload?> fetchProofFile(
    String reviewId,
    String rowId,
    ReviewStage stage,
  );
}

/// A stored proof attachment retrieved for viewing.
class ProofFileDownload {
  final String name;
  final String mime;

  /// Raw base64 as stored — decode to bytes to open/save it.
  final String base64Data;
  const ProofFileDownload({
    required this.name,
    required this.mime,
    required this.base64Data,
  });
}
