import '../../../../core/api/json_parse.dart';
import '../../../auth/data/models/user.dart';
import 'incentive_snapshot.dart';
import 'monthly_review.dart';
import 'review_stage.dart';
import 'stage_status.dart';

/// Lightweight list-row projection of a [MonthlyReview].
///
/// Dashboards fetch a list of these (cheap; no rows / no records) and
/// hydrate the full review lazily when a row is tapped. Whether the
/// current stage needs the caller's action is role-dependent, so it's
/// computed per-caller via [needsActionBy] rather than baked in.
class MonthlyReviewSummary {
  final String id;
  final String employeeId;
  final String employeeName;
  final String employeeCode;
  final String? employeeGrade;

  /// The employee's job designation — "Cluster Manager", "Sr. Accountant".
  ///
  /// Stored in the backend's `position` column and surfaced elsewhere as
  /// `Employee.position`; named for what it IS on screen rather than for the
  /// column, because "position" reads as an index in list code.
  ///
  /// Null when the API has not shipped it yet — the list query has to select
  /// `e.position` explicitly. Callers must treat null as "unknown" and render
  /// nothing, never a placeholder.
  final String? employeeDesignation;

  /// The employee's reporting manager. [managerId] is what decides whether the
  /// caller may rate this review (a relationship, not a role) — see
  /// [needsActionBy]. Null when nobody is mapped as their manager.
  final String? managerId;
  final String? managerName;

  final int year;
  final int month;
  final String monthLabel;

  final ReviewStage currentStage;
  final StageStatus currentStageStatus;

  /// Agreed weighted score so far (0–100) — shown on the tile.
  final double finalScorePct;

  /// The employee's configured monthly-incentive ceiling.
  final double? incentiveEligibleAmount;

  /// Incentive payout lifecycle — PAID once Accounts/Finance has settled it.
  final PayoutStatus payoutStatus;

  /// The employee's project location (e.g. "Adept, Pune") — shown on the
  /// review dashboard to mirror the performance-incentive report. Null when the
  /// employee has no location mapped.
  final String? projectLocation;

  /// True when some stage of this review was sent BACK for rework. Lets a list
  /// badge it without fetching each review's stage records.
  final bool reworkRequested;

  /// The self-rating weighted % for this month (0–100), or null when the
  /// employee hasn't self-rated. Feeds the performance-incentive report.
  final double? selfScorePct;

  /// The management/review weighted % for this month (0–100) — the management
  /// override if present, else the RM/HR/Accounts review average. Null until
  /// the review has been rated. Feeds the performance-incentive report.
  final double? managementReviewPct;

  /// When management signed the month off (Save & Lock). Null while it has
  /// not. Mark paid needs it — the server refuses without it.
  final DateTime? managementLockedAt;

  const MonthlyReviewSummary({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.employeeCode,
    this.employeeGrade,
    this.employeeDesignation,
    this.managerId,
    this.managerName,
    required this.year,
    required this.month,
    required this.monthLabel,
    required this.currentStage,
    required this.currentStageStatus,
    this.finalScorePct = 0,
    this.incentiveEligibleAmount,
    this.payoutStatus = PayoutStatus.pending,
    this.projectLocation,
    this.reworkRequested = false,
    this.selfScorePct,
    this.managementReviewPct,
    this.managementLockedAt,
  });

  /// Wire form from the monthly-review backend's list endpoint.
  ///
  /// The backend sends both the formal pipeline cursor (`currentStage`) and
  /// scores-derived progress (`displayStage`/`displayStageStatus` — the
  /// furthest rating stage that actually carries scores, since in-place
  /// `save-scores` never advances the cursor). The tile should show real
  /// progress, so prefer the display fields and fall back to the cursor for
  /// older backends that don't send them.
  factory MonthlyReviewSummary.fromJson(Map<String, dynamic> json) =>
      MonthlyReviewSummary(
        id: JsonParse.parseString(json['id']) ?? '',
        employeeId: JsonParse.parseString(json['employeeId']) ?? '',
        employeeName: JsonParse.parseString(json['employeeName']) ?? '',
        employeeCode: JsonParse.parseString(json['employeeCode']) ?? '',
        employeeGrade: JsonParse.parseString(json['employeeGrade']),
        // Dual-read: the summary endpoint names it employeeDesignation, while
        // anything serialising an employee row directly still calls it
        // position. Same value either way.
        employeeDesignation:
            JsonParse.parseString(json['employeeDesignation']) ??
                JsonParse.parseString(json['employeePosition']) ??
                JsonParse.parseString(json['position']),
        managerId: JsonParse.parseString(json['managerId']),
        managerName: JsonParse.parseString(json['managerName']),
        year: JsonParse.parseInt(json['year']) ?? 0,
        month: JsonParse.parseInt(json['month']) ?? 1,
        monthLabel: JsonParse.parseString(json['monthLabel']) ?? '',
        currentStage: ReviewStage.fromApi(
            JsonParse.parseString(json['displayStage']) ??
                JsonParse.parseString(json['currentStage'])),
        currentStageStatus: StageStatus.fromApi(
            JsonParse.parseString(json['displayStageStatus']) ??
                JsonParse.parseString(json['currentStageStatus'])),
        finalScorePct: JsonParse.parseDouble(json['finalScorePct']) ?? 0,
        incentiveEligibleAmount:
            JsonParse.parseDouble(json['incentiveEligibleAmount']),
        payoutStatus:
            PayoutStatus.fromApi(JsonParse.parseString(json['payoutStatus'])),
        // Object on the wire in some payloads ({id, name}), a flat string in
        // others — take the NAME, never the stringified map. `parseString`
        // falls back to `value.toString()`, so an unguarded read would put a
        // literal "{id: loc_x, name: HO}" on the card. The manager module's
        // TeamMember already had to fix exactly this; see its live-contract
        // test.
        projectLocation: () {
          final loc = JsonParse.parseMap(json['projectLocation']);
          return loc != null
              ? JsonParse.parseString(loc['name'])
              : JsonParse.parseString(json['projectLocation']);
        }(),
        reworkRequested: JsonParse.parseBool(json['reworkRequested']) ?? false,
        managementLockedAt: json['managementLockedAt'] is String
            ? DateTime.tryParse(json['managementLockedAt'] as String)
            : null,
        selfScorePct: JsonParse.parseDouble(json['selfScorePct']),
        managementReviewPct: JsonParse.parseDouble(json['managementReviewPct']),
      );

  /// Projection from a full review — used by the mock and any backend
  /// summary endpoint that returns whole reviews.
  factory MonthlyReviewSummary.fromReview(MonthlyReview r) =>
      MonthlyReviewSummary(
        id: r.id,
        employeeId: r.employeeId,
        employeeName: r.employeeName,
        employeeCode: r.employeeCode,
        employeeGrade: r.grade,
        managerId: r.managerId,
        managerName: r.managerName,
        year: r.period.year,
        month: r.period.month,
        monthLabel: r.period.label,
        // Derived from actual scores, not the frozen pipeline cursor —
        // in-place `save-scores` never advances `currentStage`.
        currentStage: r.displayStage,
        currentStageStatus: r.displayStatus,
        finalScorePct: r.finalScorePct,
        incentiveEligibleAmount: r.eligibleAmount,
        payoutStatus: r.payoutStatus,
        reworkRequested: r.stageRecords.values.any((rec) => rec.returned),
        managementLockedAt: r.managementLockedAt,
        selfScorePct: r.weightedScorePct(ReviewStage.selfRating),
        managementReviewPct:
            r.weightedScorePct(ReviewStage.managementReview) > 0
                ? r.weightedScorePct(ReviewStage.managementReview)
                : r.reviewWeightedPct,
      );

  /// True when the employee's self-rating for this month has actually been
  /// filled in.
  ///
  /// [currentStage] here is the backend's `displayStage` — derived from the
  /// scores that really exist, not the pipeline cursor (in-place `save-scores`
  /// never advances that cursor). So self-rating counts as done when the review
  /// has moved past it, or it IS the display stage and carries scores.
  ///
  /// The home dashboard needs this because its card/banner state comes from the
  /// LEGACY `kra.reviews` table, which a monthly self-rating never updates.
  bool get selfRatingSubmitted {
    if (currentStage.isTerminal) return true;
    if (currentStage == ReviewStage.selfRating) {
      return currentStageStatus == StageStatus.submitted;
    }
    return currentStage.index > ReviewStage.selfRating.index;
  }

  /// True when the caller can act on the current stage — i.e. their dashboard
  /// should badge this row as "needs my action".
  ///
  /// The rating stages that involve a person are relationships, not roles, so
  /// [userId] resolves them against this row: self-rating belongs to
  /// [employeeId], reporting-manager rating to [managerId] — whatever either
  /// party's role happens to be. Org-level stages stay role-gated.
  bool needsActionBy(UserRole role, {String? userId}) =>
      needsActionByAny({role}, userId: userId);

  /// Multi-role form of [needsActionBy]: true when ANY of [roles] is asked to
  /// act. The relationship stages are unaffected — they answer to
  /// [employeeId] / [managerId], never to a role — so only the org-level tail
  /// consults the set.
  bool needsActionByAny(Set<UserRole> roles, {String? userId}) {
    // Resolve against [displayStage], NOT the raw cursor. They diverge exactly
    // when the stored stage outran its scores, and keying the badge off the
    // cursor then contradicts the chip on the same row: a header stuck at
    // MANAGEMENT_REVIEW with nothing scored told every HR admin "needs your
    // action" while the chip beside it read Self-Rating. Whoever the row is
    // shown as belonging to is who it should ask.
    final stage = displayStage;
    if (stage.isTerminal) return false;
    if (currentStageStatus == StageStatus.submitted) return false;
    if (stage == ReviewStage.selfRating) {
      return userId != null && userId == employeeId;
    }
    if (stage == ReviewStage.reportingManagerRating) {
      return userId != null && managerId != null && userId == managerId;
    }
    return stage.isActionableByAny(roles);
  }

  /// The FIXED incentive for the whole quarter — the monthly eligible ceiling
  /// × 3 months. The maximum the employee could earn across the quarter,
  /// independent of performance.
  double get quarterlyFixedIncentive => (incentiveEligibleAmount ?? 0) * 3;

  /// The incentive actually PAYABLE for this month's review — the monthly
  /// eligible ceiling scaled by the achieved score. What the employee earns
  /// this month before the quarterly settlement.
  double get payableIncentive =>
      (incentiveEligibleAmount ?? 0) * finalScorePct / 100;

  /// The incentive has been settled.
  bool get payoutPaid => payoutStatus == PayoutStatus.paid;

  /// True when this review carries a score ANYWHERE — the only honest evidence
  /// that somebody actually rated it.
  ///
  /// Note what is NOT evidence: [payoutPaid]. A payout flag is bookkeeping, not
  /// a rating, and treating it as proof of work is what let a review with an
  /// entirely empty sheet render as "Completed · Paid · 0%".
  ///
  /// A genuine zero is distinguishable from never-rated: an employee who scored
  /// 0 has `selfScorePct == 0`, which is non-null, so this still reports true
  /// for them.
  bool get hasAnyScore =>
      finalScorePct > 0 || selfScorePct != null || managementReviewPct != null;

  /// The payout flag CORROBORATED by an actual score.
  ///
  /// What a "Paid" badge should be driven by: claiming an incentive was settled
  /// for a review nobody ever rated is worse than showing nothing, because it
  /// reads as money already out of the door. [payoutPaid] itself is left alone —
  /// the incentive maths and the quarterly report depend on the raw flag.
  bool get payoutSettled => payoutPaid && hasAnyScore;

  /// The furthest rating stage the summary's SCORES prove was reached, or null
  /// when nothing beyond Self-Rating has a score yet. Read off the score fields
  /// the list endpoint carries, so it survives a stage cursor that in-place
  /// score saves left frozen (the backend advances [currentStage] on a formal
  /// stage submit, not on an edit-in-place `save-scores`).
  ///
  /// `managementReviewPct` is non-null once the Review/Management cycle has any
  /// score, so it maps to Management Review — the phase a completed Review sits
  /// at. (The summary can't tell a management override from a Review average, so
  /// this can read one notch ahead for a still-in-progress Review; that only
  /// ever applies when the cursor is frozen, and never regresses a live cursor.)
  ReviewStage? get _scoredStage {
    // A settled payout implies the pipeline ran to the end — but only when a
    // score corroborates it. Reading `payoutPaid` alone contradicted this
    // getter's own contract ("what the SCORES prove"), so a stale payout flag on
    // an unrated review promoted it all the way to Completed.
    if (payoutPaid && hasAnyScore) return ReviewStage.completed;
    if (managementReviewPct != null) return ReviewStage.managementReview;
    if (selfScorePct != null) return ReviewStage.selfRating;
    return null;
  }

  /// Stage to SHOW on dashboards: the cursor, CAPPED at what the scores can
  /// account for.
  ///
  /// The cursor alone cannot be trusted. It advances off whatever is scored and
  /// is also set outright by mark-paid, so reviews sit at COMPLETED carrying
  /// nothing but a self-rating — reported as "even the second stage review is
  /// pending and it is showing completed".
  ///
  /// Trusting it "once it is past Self-Rating as long as SOMETHING is scored"
  /// was too weak a test: one self score satisfied it, and every later claim
  /// rode through unchecked. The rule now is per stage — a stage may be shown
  /// as reached only when the evidence reaches it.
  ///
  /// The cursor is allowed to sit exactly ONE stage beyond the evidence,
  /// because a stage is "current" while it AWAITS action: its own scores do not
  /// exist yet, and that is the normal, correct state for the stage in hand.
  /// Anything further is claiming work nothing can corroborate.
  ReviewStage get displayStage {
    // A cursor PAST Self-Rating with nothing scored behind it cannot be a real
    // state, so it is refused rather than echoed. The pipeline only advances off
    // the back of a score: `save-scores` moves the cursor to
    // REPORTING_MANAGER_RATING *because* self scores landed, and MANAGEMENT_REVIEW
    // is only surfaced once every KRA has been scored by its assigned reviewer
    // (the server's own `reviewDone`, which requires rows). So a stage claim with
    // zero scores means the header outlived its score rows.
    //
    // This covers COMPLETED ("Completed · 0%" over an empty sheet) and equally
    // MANAGEMENT_REVIEW, which is how the same corruption showed up on the
    // quarter dashboard while the monthly list correctly read Self-Rating.
    final proven = _provenStage;

    // Nothing scored at all: whatever the cursor says, the work has not
    // started. Covers COMPLETED over an empty sheet and MANAGEMENT_REVIEW
    // over one.
    if (proven == null) return ReviewStage.selfRating;

    // Completed is only credible once the payout is settled AND something was
    // rated — payoutSettled is that pair. Otherwise the ceiling is one stage
    // past the evidence.
    final ceiling = payoutSettled ? ReviewStage.completed : proven.next;
    if (currentStage.pipelineIndex > ceiling.pipelineIndex) return ceiling;

    // Below the ceiling the cursor leads, with ONE repair: a cursor frozen at
    // Self-Rating, because an in-place save-scores does not advance it.
    //
    // Promotion is confined to that case on purpose. Generalising it would
    // read managementReviewPct — which carries the Review AVERAGE when there
    // is no override — as proof management had signed off, bumping a review
    // still mid-stage-2 to Management Review.
    if (currentStage == ReviewStage.selfRating) {
      final scored = _scoredStage;
      if (scored != null && scored.pipelineIndex > currentStage.pipelineIndex) {
        return scored;
      }
    }
    return currentStage;
  }

  /// The furthest stage the SCORES can corroborate as reached.
  ///
  /// Distinct from [_scoredStage], which folds in the payout flag: this one
  /// answers only "how far does the rating evidence go", because it is used to
  /// bound a cursor that may itself have been set by the payout.
  ReviewStage? get _provenStage {
    // managementReviewPct carries the Review average when there is no
    // management override, so it cannot tell stage 2 from stage 3 apart. It is
    // therefore evidence that the Review phase has scores, not that management
    // has signed off — which is why the ceiling adds only one stage on top.
    if (managementReviewPct != null) return ReviewStage.managementReview;
    // finalScorePct included so that `proven == null` means exactly the same
    // thing as `!hasAnyScore`. Without it a review carrying only a final score
    // fell through to null and was reported as never started.
    if (selfScorePct != null || finalScorePct > 0) {
      return ReviewStage.selfRating;
    }
    return null;
  }

  /// Status of [displayStage]: submitted once the review is terminal/paid or the
  /// scores prove the shown stage was reached; otherwise the cursor's own status
  /// (nothing scored yet → still in progress / pending).
  StageStatus get displayStatus {
    // Same guard as [displayStage]: a review with nothing scored has submitted
    // nothing, whatever the stored status column claims. Without this the pill
    // still renders green ("submitted") behind a stale cursor.
    if (!hasAnyScore) return StageStatus.inProgress;

    // Asked of the stage actually SHOWN, not the cursor. Reading the cursor
    // here reintroduced the bug the cap removes: a review capped back to the
    // Review phase still rendered a green "submitted" pill because the stored
    // cursor said COMPLETED.
    final shown = displayStage;
    if (shown.isTerminal) return StageStatus.submitted;

    // The shown stage is the one awaiting action, so it is only "submitted"
    // when the cursor agrees it has moved on.
    // The stage was CAPPED — the cursor claimed more than the scores support,
    // so the stage now shown is precisely the one still awaiting work. Calling
    // that "submitted" would restate the bug in the pill.
    if (shown.pipelineIndex < currentStage.pipelineIndex) {
      return StageStatus.inProgress;
    }
    if (currentStage != ReviewStage.selfRating) return currentStageStatus;
    return _scoredStage == null ? currentStageStatus : StageStatus.submitted;
  }

  /// True when this month's review carries real rating ACTIVITY — a score
  /// exists somewhere, or the pipeline has moved past Self-Rating. A freshly
  /// generated month (the row exists, nobody has rated yet) is false.
  ///
  /// This is what tells "this month hasn't started" apart from "this month is
  /// at Self-Rating with the self-rating already in" — a distinction the stage
  /// chip alone can't express, since both read "Self-Rating".
  /// Reads the cursor and the scores DIRECTLY rather than going through
  /// [displayStatus]: that getter reports "submitted" for a paid review, and
  /// since a payout flag is not a rating, routing through it made an unrated
  /// review look like real activity — circular, and wrong in exactly the case
  /// this is meant to detect.
  bool get hasRatingActivity =>
      hasAnyScore ||
      currentStage != ReviewStage.selfRating ||
      currentStageStatus == StageStatus.submitted;

  /// True when a month's [summaries] are worth LANDING on: somebody has rated
  /// something, or a row still awaits this caller's own action.
  ///
  /// The "needs my action" half matters as much as the activity half. An
  /// employee whose current month is untouched still owes a self-rating there,
  /// so the dashboard must never skip past it to an older, busier month and
  /// hide the one thing they have to do.
  static bool anyWorthLanding(
    Iterable<MonthlyReviewSummary> summaries, {
    Set<UserRole> roles = const {},
    String? userId,
  }) =>
      summaries.any((s) =>
          s.hasRatingActivity || s.needsActionByAny(roles, userId: userId));

  /// The management review has been done (management scored, or the review has
  /// already moved on to payout / completed) — so the incentive can be settled.
  bool get managementReviewDone {
    if (currentStage == ReviewStage.incentivePayout ||
        currentStage == ReviewStage.completed) {
      return true;
    }
    return currentStage == ReviewStage.managementReview &&
        currentStageStatus == StageStatus.submitted;
  }

  /// Whether the rated month is over (IST): it cannot be paid while running.
  bool monthEndedAt(DateTime now) {
    final next = month == 12
        ? DateTime.utc(year + 1, 1, 1)
        : DateTime.utc(year, month + 1, 1);
    return !now
        .toUtc()
        .isBefore(next.subtract(const Duration(hours: 5, minutes: 30)));
  }

  /// Whether [role] may settle the incentive for THIS review right now: the
  /// month is over, management has signed it off (Save & Lock), it isn't
  /// already paid, it isn't [userId]'s own review, and the role is a payout
  /// actor (Accounts / HR / HR-admin). Drives the dashboard's "mark paid"
  /// check. The server also requires every KRA to carry a management rating
  /// and refuses with the reason if one does not.
  bool canMarkPaidBy(UserRole role, {String? userId, DateTime? now}) =>
      markPaidBlockerFor(role, userId: userId, now: now) == null;

  /// WHY [role] cannot settle this incentive right now, or null when they can.
  ///
  /// The same rules as [canMarkPaidBy], kept as one expression so the UI can
  /// say what is missing instead of hiding the control and leaving the user to
  /// guess. A hidden button is indistinguishable from a feature that does not
  /// exist — which is exactly how this was reported.
  ///
  /// Order matters: the first unmet condition is the one worth naming, and the
  /// earliest step in the month's life comes first (the month has to end
  /// before management can sign it off). [MarkPaidBlocker.notPayoutRole] and
  /// [MarkPaidBlocker.ownReview] are facts about the VIEWER rather than the
  /// review, so the UI shows no control at all for those — nothing the user
  /// does to this review could change them.
  MarkPaidBlocker? markPaidBlockerFor(
    UserRole role, {
    String? userId,
    DateTime? now,
  }) {
    if (!ReviewStage.incentivePayout.actorRoles.contains(role)) {
      return MarkPaidBlocker.notPayoutRole;
    }
    if (userId != null && userId == employeeId) {
      return MarkPaidBlocker.ownReview;
    }
    if (payoutPaid) return MarkPaidBlocker.alreadyPaid;
    if (!monthEndedAt(now ?? DateTime.now())) {
      return MarkPaidBlocker.monthNotEnded;
    }
    if (!managementReviewDone) return MarkPaidBlocker.managementNotDone;
    if (managementLockedAt == null) return MarkPaidBlocker.notSignedOff;
    return null;
  }
}

/// Why an incentive cannot be marked paid yet.
///
/// The client's half of the answer. The server adds one more that cannot be
/// known from a summary — every KRA must carry a management rating — and
/// refuses with that reason on the call itself.
enum MarkPaidBlocker {
  /// The viewer holds no payout seat (Accounts / HR admin / super admin).
  notPayoutRole,

  /// The viewer is the employee being paid. Nobody settles their own incentive.
  ownReview,

  /// Already settled — the tile shows a Paid badge instead.
  alreadyPaid,

  /// The rated month is still running; it cannot be paid while in progress.
  monthNotEnded,

  /// Management has not rated yet.
  managementNotDone,

  /// Management rated but has not committed it with Save & Lock.
  notSignedOff,
}
