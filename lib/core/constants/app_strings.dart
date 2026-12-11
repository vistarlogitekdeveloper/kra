/// All user-facing strings. Centralizing these makes future
/// localization (Hindi, Marathi) trivial — just swap this file.
class AppStrings {
  AppStrings._();

  // ───── Admin review dashboard ─────
  static const String adminDashTitle = 'Review Dashboard';
  static const String adminDashEmpty = 'No reviews for this month.';
  static const String adminDashFilterAll = 'All KRAs';
  static const String adminDashFilterHint = 'Filter by KRA';
  static const String adminDashColEmployee = 'Employee';
  static const String adminDashColLocation = 'Location';
  static const String adminDashColGrade = 'Grade';
  static const String adminDashColStage = 'Stage';
  static const String adminDashColScore = 'Score';
  static const String adminDashColIncentive = 'Incentive';
  // Incentive column shows the performance-based payable amount headline, with
  // the fixed quarterly ceiling beneath it.
  static const String adminDashColPayable = 'Payable';
  static const String adminDashFixedPrefix = 'Qtr fixed';
  static const String adminDashNeedsReview = 'Awaiting your review';
  static const String adminDashSearchHint = 'Search employees…';

  // ───── HR review-compliance report ─────
  // Who has reviewed and who has not, per employee, for one month. Complements
  // the Review Dashboard: that shows how far a review has got, this shows which
  // reviewer is holding it up.
  static const String complianceTitle = 'Review compliance';
  static const String complianceSubtitle =
      'Who has reviewed and who has not, employee by employee, for a month.';
  static const String complianceColSl = 'SL';
  static const String complianceColName = 'Employee';
  static const String complianceColSelf = 'Self rating';
  static const String complianceColFinance = 'Finance';
  static const String complianceColHr = 'HR';
  static const String complianceColManager = 'Reporting mgr';
  static const String complianceColOps = 'Ops Exc.';
  static const String complianceColFinal = 'Final approval';
  static const String complianceSubmitted = 'Submitted';
  static const String complianceNotSubmitted = 'Not submitted';
  static const String complianceStatEmployees = 'Employees';
  static const String complianceStatSubmitted = 'Self-rated';
  static const String complianceStatApproved = 'Approved';
  static const String complianceLegendYes = 'Reviewed';
  static const String complianceLegendNo = 'Pending';
  static const String complianceLegendNa = 'No KRA for that reviewer';
  static const String complianceLoading =
      'Building the report — this reads each employee\'s full sheet, so it '
      'takes a few seconds.';
  static const String complianceEmpty = 'No reviews for this month.';
  // Stated on the report itself rather than left as a mystery blank column.
  static const String complianceOpsNote =
      'Ops Excellence is not a reviewer the app assigns KRAs to — each KRA is '
      'owned by the reporting manager, HR or Accounts — so that column is not '
      'tracked.';

  /// Told to the user, because a table row gives no visual hint that it opens
  /// anything.
  static const String complianceTapHint =
      "Tap any row to open that employee's KRA sheet and fill in what is "
      'missing.';
  static String complianceOpenSheet(String name) => "Open $name's KRA sheet";

  /// Shown when some reviews could not be fetched. Named plainly, because the
  /// figures above it are then a SAMPLE and acting on them as a full list would
  /// miss people.
  static String complianceSkipped(int count) =>
      '$count review${count == 1 ? '' : 's'} could not be loaded, so the '
      'counts below exclude them. Retry to try again.';

  // ───── Quarterly KRA sheet ─────

  /// Cell tag for a Review/Management cell whose month has started but whose
  /// self-rating has not landed. The reviewer owes nothing yet, so showing
  /// their name as pending would send them after work that cannot be done.
  static const String quarterlyAwaitingSelfTag = 'Self';
  static const String quarterlySheetTitle = 'Quarterly KRA Sheet';

  // ───── Sheet header identity line ─────
  //
  // Spelled out, not abbreviated. "Mgr: Super Admin" read as an app quirk
  // rather than as what it is — the reporting manager actually stored against
  // the employee — so a wrong value looked like a display bug and went
  // unquestioned. The label has to name the field it is reporting.
  static const String sheetMetaGrade = 'Grade';
  static const String sheetMetaManager = 'Reporting Manager';
  static const String sheetMetaLocation = 'Location';

  /// Only when the review carries NO manager id either: an absent name beside
  /// a present id is an orphaned row, not an unassigned employee, and saying
  /// "not assigned" there would be wrong.
  static const String sheetMetaManagerUnassigned = 'Not assigned';

  /// The identity line under the employee's name on the quarterly sheet.
  ///
  /// Every part is optional and a null one is DROPPED rather than rendered as
  /// a placeholder, because null here means "this payload did not carry it",
  /// which is not the same claim as "the employee has none". The one exception
  /// is [managerUnassigned], which the caller sets only when it can tell the
  /// difference.
  static String sheetEmployeeMeta({
    String? employeeCode,
    String? grade,
    String? managerName,
    bool managerUnassigned = false,
    String? projectLocation,
  }) {
    String? clean(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();
    final manager = clean(managerName) ??
        (managerUnassigned ? sheetMetaManagerUnassigned : null);
    final location = clean(projectLocation);
    final grd = clean(grade);
    return [
      if (clean(employeeCode) case final code?) code,
      if (grd != null) '$sheetMetaGrade $grd',
      if (manager != null) '$sheetMetaManager: $manager',
      if (location != null) '$sheetMetaLocation: $location',
    ].join('  ·  ');
  }

  static const String quarterlyPayoutTitle = 'Quarter payout';
  static const String quarterlyPayoutAmount = 'Payout this quarter';

  // Rating windows reopened by a super admin (docs/RATING_ACCESS.md). Without
  // a notice, a reopened July just looks like a bug that made old cells
  // editable — or, worse, nobody notices they can now finish it.
  //
  // [months] is already a readable list, e.g. "July 2026 and August 2026" or
  // "July 2026 (Self-rating, HR)".
  static String quarterlyReopenedUntil(String months, String date) =>
      '$months reopened for rating until $date.';
  static String quarterlyReopenedNoEnd(String months) =>
      '$months reopened for rating by the administrator.';

  // Reporting-manager rating ceiling. A manager moderates a self-assessment
  // downward; they cannot rate above what the employee claimed for that KRA.
  static const String sheetCapPrefix = "Capped at the employee's self-rating:";
  static const String sheetCapNoSelfRating =
      'The employee has not self-rated this KRA yet — their rating sets the '
      'ceiling for yours.';

  // Submitting the self-rating. Final for the employee: it advances the review
  // to their reporting manager and emails them (CC HR).
  static const String selfSubmitAction = 'Submit self-rating';
  static const String selfSubmitHint =
      'Rated everything? Submit to send it to your reporting manager.';
  static const String selfSubmitConfirmTitle = 'Submit your self-rating?';
  static const String selfSubmitConfirmMessage =
      'Your reporting manager will be notified and will review these ratings. '
      'You can still be asked to revise them if something needs a change.';
  static const String selfSubmitConfirmAction = 'Submit';
  static const String selfSubmitDoneTitle = 'KRA submitted successfully';
  static const String selfSubmitDoneMessage =
      'Your self-rating has been submitted and your reporting manager has been '
      'notified.';
  static const String selfSubmitFailed = 'Could not submit:';
  static const String selfSubmitAlreadyDone = 'Self-rating submitted';
  static const String selfSubmitAlreadyMoved =
      'This month has already moved on to your reporting manager, so it can no '
      'longer be submitted.';

  // Submitting the reporting manager's own review. Mirrors the employee's
  // submit: the per-KRA scores are already saved, this is the explicit
  // "I'm done" that advances the manager's stage. It covers ONLY the KRAs
  // assigned to the reporting manager — HR and Accounts submit their own.
  static const String mgrSubmitAction = 'Submit my review';
  static const String mgrSubmitHint =
      'Rated the KRAs assigned to you? Submit to finalise your review.';
  static const String mgrSubmitConfirmTitle = 'Submit your review?';
  static const String mgrSubmitConfirmMessage =
      'This finalises the ratings for the KRAs assigned to you as reporting '
      'manager. HR and Accounts rate their own KRAs separately. You will not '
      'be able to change your scores afterwards.';
  static const String mgrSubmitConfirmAction = 'Submit';
  static const String mgrSubmitDoneTitle = 'Review submitted successfully';
  static const String mgrSubmitDoneMessage =
      'Your ratings for the KRAs assigned to you have been submitted.';
  static const String mgrSubmitFailed = 'Could not submit:';
  static const String mgrSubmitAlreadyMoved =
      'This month has already moved past your review, so it can no longer be '
      'submitted.';

  /// Shown in the confirm dialog so a partial submit is a conscious act:
  /// "You have rated 3 of 5 KRAs assigned to you."
  static String mgrSubmitCoverage(int rated, int total) =>
      'You have rated $rated of $total ${total == 1 ? 'KRA' : 'KRAs'} '
      'assigned to you.';

  // Returning a self-rating for rework.
  // Months the Reopen picker lists but cannot act on. The server gates the
  // unlock on the same MANAGEMENT_REVIEW window as the lock, so a month whose
  // window has shut can only be reopened by a super admin lifting the window
  // first — and the copy has to say that, because the alternative (leaving the
  // month out) is what made a locked August look as though it had vanished
  // from the quarter.
  static const String sheetReopenBlockedHeading = 'Cannot be reopened here';
  static String sheetReopenBlockedOn(String date) =>
      'Rating for this month closed on $date. A super admin can reopen it from '
      'Organizations → Rating access.';
  static const String sheetReopenBlockedNoDate =
      'Rating for this month is closed. A super admin can reopen it from '
      'Organizations → Rating access.';

  // The management sign-off bar. THREE states, not two.
  //
  // A quarter can be partly locked — and reopening a month's rating window
  // from Organizations → Rating access is what creates that state, because it
  // brings a locked month back into the bar's scope beside unlocked ones. The
  // bar used to offer Reopen only when EVERY month was locked, so the act of
  // opening August's window removed the only control that could unlock it.
  //
  // The two locks are genuinely different and the copy has to say so: the
  // rating window decides WHEN management may write, the review's own lock
  // decides whether the incentive is settled. Opening the first does not
  // clear the second.
  static const String sheetMgmtLockTitle = 'Management review';
  static const String sheetMgmtLockTitleLocked = 'Management review locked';
  static String sheetMgmtLockTitleMixed(int locked, int total) =>
      'Management review — $locked of $total months locked';
  static const String sheetMgmtLockBody =
      'Saves the Management column — the Review score for every KRA you '
      'haven’t changed, plus your edits — and locks the incentive to it.';
  static const String sheetMgmtLockBodyLocked =
      'The incentive is locked to these management scores. Reopen to change '
      'them.';
  static const String sheetMgmtLockBodyMixed =
      'Save & Lock covers the months still open. Reopen to change one that is '
      'already locked — reopening a month for rating does not unlock it.';

  /// Fallback only — a server that explains itself (503 SRV_BLOB_UNREACHABLE,
  /// "stored on a file service this server cannot reach") has its own message
  /// shown instead, because that one names the fix.
  static const String sheetProofOpenFailed =
      'Could not open the attachment. Please try again.';

  static const String sheetReworkAction = 'Send back for rework';
  static const String sheetReworkTitle = 'Send self-rating back for rework?';
  static const String sheetReworkMessage =
      'The employee will be asked to revise their self-rating for this month. '
      'Their existing scores stay visible until they change them.';
  static const String sheetReworkConfirm = 'Send back';
  static const String sheetReworkReasonLabel = 'What needs revisiting?';
  static const String sheetReworkReasonHint =
      'Explain the anomaly so the employee knows what to correct';
  static const String sheetReworkReasonRequired =
      'Please say what needs revisiting.';
  static const String sheetReworkDone = 'Sent back for rework.';

  // Per-rating reason + proof captured in the sheet's rating dialog (applies
  // to both the Self and the Reporting-Manager rating of each KRA).
  static const String ratingAchievementLabel = 'Achievement %';
  static const String ratingAchievementHint = '0 – 100';
  static const String ratingReasonLabel = 'Reason for this rating';
  static const String ratingReasonHint =
      'Briefly justify the score (what was achieved / missed).';
  static const String ratingProofNoteLabel = 'Proof (link or note)';
  static const String ratingProofNoteHint =
      'Paste an evidence link, or note where the proof lives.';
  static const String ratingProofFileLabel = 'Proof file';
  static const String ratingProofFileAdd = 'Attach proof file';
  static const String ratingProofFileReplace = 'Replace';
  static const String ratingProofFileRemove = 'Remove';

  /// Shown under a freshly PICKED file, before Save. The upload IS wired —
  /// the bytes go up as base64 with the score and the server stores them in
  /// `proof_file_data`, served back by `GET /reviews/monthly/:id/proof`. The
  /// previous wording ("file upload isn't wired to the server yet") was
  /// left over from before that shipped and told every employee their
  /// evidence was going nowhere.
  static const String ratingProofFileKeptNote =
      'Not uploaded yet — it is sent when you tap Save.';
  static const String ratingViewTitle = 'Rating details';
  static const String ratingNoReason = 'No reason given.';
  static const String ratingNoProof = 'No proof provided.';
  static const String ratingSelf = 'Self';
  static const String ratingManager = 'Manager';

  // ───── App ─────
  static const String appName = 'Vistar KRA';
  static const String appTagline = 'KRA Review & Incentive Management';
  static const String companyName = 'Vistar Logitek Pvt. Ltd.';

  // ───── Login screen ─────
  static const String loginWelcome = 'Welcome back';
  static const String loginSubtitle = 'Sign in to continue to your dashboard';
  static const String loginEmailLabel = 'Email';
  static const String loginEmailHint = 'you@vistar.com';
  // The login identifier accepts an email OR an employee ID (many staff share
  // a role mailbox / have no personal email, so the unique login key is the
  // employee code). The value is sent in the `email` field; the backend
  // resolves it against employee_code OR email.
  static const String loginIdentifierLabel = 'Email or Employee ID';
  static const String loginIdentifierHint = 'you@vistar.com or VLPL0123';
  static const String loginPasswordLabel = 'Password';
  static const String loginPasswordHint = 'Enter your password';
  static const String loginRememberMe = 'Remember me';
  static const String loginForgotPassword = 'Forgot password?';
  static const String loginButton = 'Sign In';
  static const String loginFooter = 'Need help? Contact HR at hr@vistar.com';

  // ───── Forgot / reset password ─────
  static const String forgotTitle = 'Reset your password';
  static const String forgotSubtitle =
      'Enter your account email and we\'ll send you a link to reset your '
      'password.';
  static const String forgotSubmit = 'Send reset link';
  static const String forgotBackToLogin = 'Back to sign in';
  static const String resetTitle = 'Set a new password';
  static const String resetSubtitle =
      'Paste the code from your reset email, then choose a new password.';
  static const String resetTokenLabel = 'Reset code';
  static const String resetTokenHint = 'From your reset email';
  static const String resetNewPasswordLabel = 'New password';
  static const String resetConfirmPasswordLabel = 'Confirm new password';
  static const String resetSubmit = 'Update password';
  static const String resetPasswordsDontMatch = 'Passwords do not match';
  static const String resetTokenRequired = 'Enter the code from your email';

  // ───── Admin: set employee password ─────
  static const String setPasswordTitle = 'Reset password';
  static const String setPasswordSubtitle =
      'Set a new password for this employee. Share it with them securely.';
  static const String setPasswordLabel = 'New password';
  static const String setPasswordForceReset = 'Require change on next sign-in';
  static const String setPasswordSubmit = 'Set password';
  // Employee-initiated password change (authenticated; proves intent with the
  // current password, unlike the emailed-token reset flow).
  static const String changePasswordTitle = 'Change password';
  static const String changePasswordSubtitle =
      'Enter your current password, then choose a new one of at least 8 '
      'characters.';
  static const String changePasswordCurrentLabel = 'Current password';
  static const String changePasswordNewLabel = 'New password';
  static const String changePasswordConfirmLabel = 'Confirm new password';
  static const String changePasswordSubmit = 'Update password';
  static const String changePasswordSuccess = 'Password updated.';
  static const String changePasswordSameAsOld =
      'Please choose a password different from your current one.';
  static const String profileChangePassword = 'Change password';
  static const String setPasswordSuccess = 'Password updated';

  // ───── Dashboard ─────
  static const String dashboardLogoutTooltip = 'Logout';

  // ───── Validation ─────
  static const String validationEmailRequired = 'Please enter your email';

  // Forgot password takes what login takes. A mailbox several employees
  // share resolves to nobody, so they reset with their employee code.
  static const String forgotIdentifierLabel = 'Employee code or email';
  static const String forgotIdentifierHint = 'VLPL0001 or you@vistar.com';
  static const String forgotIdentifierRequired =
      'Please enter your employee code or email';
  static const String validationEmailInvalid =
      'Please enter a valid email address';
  static const String validationIdentifierRequired =
      'Please enter your email or employee ID';
  static const String validationIdentifierInvalid =
      'Enter a valid email or employee ID';
  static const String validationPasswordRequired = 'Please enter your password';
  static const String validationPasswordTooShort =
      'Password must be at least 8 characters';
  static const String validationRequired = 'This field is required';
  static const String validationNumberRequired = 'Please enter a number';
  static const String validationWeightageRange =
      'Weightage must be between 0 and 100';

  // ───── Connectivity ─────
  static const String offlineBanner = 'No internet connection';
  static const String offlineLoginDisabled =
      'You\'re offline. Reconnect to sign in.';

  // ───── Loading ─────
  static const String slowLoadHint =
      'Waking up the server… this can take up to a minute on the first load.';

  // ───── Errors (fallback / generic) ─────
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorSessionEnded =
      'Your session has ended. Please sign in again.';

  // ───── Common ─────
  static const String commonSave = 'Save';
  static const String commonCancel = 'Cancel';
  static const String commonDelete = 'Delete';
  static const String commonEdit = 'Edit';
  static const String commonAdd = 'Add';
  static const String commonNext = 'Next';
  static const String commonBack = 'Back';
  static const String commonConfirm = 'Confirm';
  static const String commonSearch = 'Search';
  static const String commonClose = 'Close';
  static const String commonRetry = 'Retry';
  static const String commonRefresh = 'Refresh';
  static const String commonContinue = 'Continue';
  static const String commonDiscard = 'Discard';
  static const String commonView = 'View';
  static const String commonAll = 'All';
  static const String commonNone = 'None';
  static const String commonSelect = 'Select';
  static const String commonClone = 'Duplicate';
  static const String commonOptional = 'Optional';
  static const String commonComingSoon = 'Coming soon';

  // ───── Route error / not-found ─────
  static const String routeErrorTitle = 'Page not available';
  static const String routeErrorMessage =
      "This page isn't available yet. Let's get you back on track.";
  static const String routeErrorGoHome = 'Go to Home';

  // ───── HR shell / bottom nav ─────
  static const String hrShellHome = 'Home';
  static const String hrShellEmployees = 'Employees';
  static const String hrShellTemplates = 'Templates';
  static const String hrShellReviews = 'Reviews';
  static const String hrShellReports = 'Reports';

  // ───── HR home ─────
  static const String hrHomeTitle = 'HR Dashboard';
  static const String hrHomeWelcome = 'Welcome back,';
  static const String hrHomeNoActiveCycle = 'No active review cycle';
  static const String hrHomeStartFirstCycle =
      'Create a review cycle to begin tracking incentives.';
  static const String hrHomeStatActiveEmployees = 'Active Employees';
  static const String hrHomeStatSelfRated = 'Self-Rated This Month';
  static const String hrHomeStatManagerApproved = 'Manager Approved';
  static const String hrHomeStatQuarterPayout = 'Quarter Payout';
  static const String hrHomeQuickActions = 'Quick Actions';
  static const String hrHomeRecentActivity = 'Recent Activity';
  static const String hrHomeQuickAddEmployee = 'Add Employee';
  static const String hrHomeQuickCreateTemplate = 'Create Template';
  static const String hrHomeQuickAssignKra = 'Assign KRAs';
  static const String hrHomeQuickReviews = 'Monthly Reviews';
  static const String hrHomeNoActivity = 'No recent activity yet.';
  static const String hrHomeDaysRemaining = 'days remaining';
  static const String hrHomeDayRemaining = 'day remaining';
  static const String hrHomeCycleEnded = 'Cycle ended';

  // ───── Employees ─────
  static const String employeesTitle = 'Employees';
  static const String employeesSearchHint = 'Search by name, code, or email';
  static const String employeesFilterAll = 'All roles';
  static const String employeesFilterStatusAll = 'Any status';
  static const String employeesFilterStatusActive = 'Active only';
  static const String employeesFilterStatusInactive = 'Inactive only';
  static const String employeesEmptyTitle = 'No employees yet';
  static const String employeesEmptyMessage =
      'Add your first employee to get started.';
  static const String employeesEmptyCta = 'Add Employee';
  static const String employeesNoSearchResults = 'No matching employees';
  static const String employeesNoSearchHint = 'Try a different search term.';
  static const String employeesActive = 'Active';
  static const String employeeDetailAssignKra = 'Assign KRA';
  static const String employeeDetailEditProfile = 'Edit Profile';
  static const String hrHeatmapMonthlyBreakdown = 'Monthly breakdown';
  static const String hrHeatmapAverage = 'Cycle average';
  static const String hrHeatmapReviewsCount = 'reviews';
  static const String hrHeatmapViewEmployees = 'View employees here';
  static const String employeesInactive = 'Inactive';
  static const String employeesActionEdit = 'Edit';
  // Delete = the backend's soft-delete (DELETE /employees/:id). The
  // employee is removed from the active roster immediately; the record is
  // retained server-side (shows under the "Inactive" filter) so it can be
  // restored. Surfaced to users as "Delete" — the internal identifiers
  // still say "deactivate".
  static const String employeesActionDeactivate = 'Delete';
  static const String employeesDeactivateConfirmTitle = 'Delete employee?';
  static const String employeesDeactivateConfirmMessage =
      'They are removed from the active roster immediately. The record is '
      'retained on the server and can be restored if this was a mistake.';
  static const String employeesDeactivateSuccess = 'Employee deleted.';
  static const String employeesDeactivateFailed =
      'Could not delete. Please try again.';

  // ───── Restore (undo a Delete / deactivate) ─────
  //
  // The counterpart of the soft delete above: POST /employees/:id/reactivate
  // puts the record back on the active roster. Nothing is rebuilt — the row was
  // never removed — so the copy promises exactly what the server does and does
  // not imply that reviews or assignments are being recreated.
  //
  // Called "Restore" because the delete's own confirmation already tells the
  // user the record "can be restored if this was a mistake"; a different verb
  // here would read as a different act.
  static const String employeesActionReactivate = 'Restore';
  static const String employeesReactivateConfirmTitle = 'Restore employee?';
  static const String employeesReactivateConfirmMessage =
      'They go back on the active roster and can sign in again. Their '
      'employee code, reporting manager, KRAs and review history are '
      'unchanged — nothing was removed when they were deleted.';
  static const String employeesReactivateSuccess = 'Employee restored.';
  static const String employeesReactivateFailed =
      'Could not restore. Please try again.';

  /// Shown when the server says the employee is already active — someone else
  /// restored them, or the list on screen is stale. Retrying cannot help, so
  /// the message says what to do instead.
  static const String employeesReactivateAlreadyActive =
      'This employee is already active. Refresh the list to see their current '
      'status.';

  /// Shown when the server refuses the delete because the employee still has
  /// an unfinished review of their OWN.
  ///
  /// The explicit warning about the cycle is the point. The old message was a
  /// flat "Could not delete. Please try again." — retrying never works, and the
  /// raw server text ("in-progress review(s)") reads as though the shared
  /// review cycle is in the way. Deleting that cycle cascades away every
  /// employee's KRA assignments, the cycle's months and the bonus slabs, so the
  /// message has to say which review it means and which one not to touch.
  static const String employeesDeactivateBlockedReviews =
      'Cannot delete: this employee still has an unfinished review of their '
      'own. Finalise or close THAT review first. Do not delete the review '
      'cycle — it is shared by everyone and removing it would wipe all KRA '
      'assignments and incentive slabs.';

  /// Shown when the employee is still somebody's reporting manager.
  // ───── Permanent delete (purge) ─────
  //
  // A SECOND, separate action from Delete/deactivate — never a replacement.
  // Deactivate refuses while reports or in-progress reviews exist, which is
  // the safe default; this one never refuses and cannot be undone.
  static const String employeePurgeAction = 'Delete permanently';
  static const String employeePurgeTitle = 'Delete permanently?';
  static const String employeePurgeIrreversible = 'This cannot be undone.';
  static const String employeePurgeNothingElse =
      'This will permanently delete this employee.';
  static const String employeePurgeOwnHeading = 'Their own records';
  static const String employeePurgeOthersHeading =
      'Records belonging to OTHER employees';
  static const String employeePurgeOthersWhy =
      'This person entered these on other employees’ sheets. Deleting them '
      'removes that work from those employees too.';
  static const String employeePurgeOthersKeptHeading =
      'Kept — what they entered for OTHER employees';
  static const String employeePurgeOthersKeptWhy =
      'These stay on the other employees’ sheets and are shown as entered by '
      'you.';
  static const String employeePurgeDetachHeading = 'Reporting lines';
  static const String employeePurgeConfirm = 'Yes, delete permanently';
  static const String employeePurgeSuccess = 'Employee deleted.';
  static const String employeePurgeFailed =
      'Could not delete permanently. Please try again.';
  static const String employeePurgeImpactFailed =
      'Could not check what this would remove. Nothing has been deleted.';

  /// A 404 on the preview or the delete means this server has no purge routes,
  /// which is a deploy state, not a failure the user can retry their way out
  /// of. Said plainly, as `orgApiMissing` does for /organizations — the
  /// generic copy above sent people hunting in the app for a backend that was
  /// simply never deployed.
  static const String employeePurgeApiMissing =
      'Permanent delete is not available on this server yet. The API needs the '
      '/employees/:id/deletion-impact and /employees/:id/purge endpoints '
      'deployed. Nothing has been deleted.';

  /// The delete answered 404 and the employee could not be re-read to find out
  /// whether that meant "already gone" or "no such route". Never reported as
  /// success: claiming a permanent delete that did not happen is the worse
  /// error by far.
  static const String employeePurgeUnconfirmed =
      'Could not confirm whether the employee was deleted. Refresh the list '
      'and check before trying again.';

  /// "3 reviews", "1 review" — a count with its noun agreed.
  static String countOf(int n, String singular, String plural) =>
      '$n ${n == 1 ? singular : plural}';

  /// "5 direct reports will be left without a manager."
  static String employeePurgeDetaches(int n) =>
      '${countOf(n, 'direct report', 'direct reports')} will be left without '
      'a manager. Reassign them first if that matters.';

  // ───── Unassigning KRAs ─────
  static const String kraUnassignAction = 'Unassign';
  static const String kraUnassignAllAction = 'Unassign all KRAs';
  static const String kraUnassignConfirmTitle = 'Unassign this KRA?';
  static const String kraUnassignConfirmMessage =
      'The assignment is removed. A review already in progress is kept.';
  static const String kraUnassignAllConfirmTitle = 'Unassign every KRA?';
  static const String kraUnassignAllConfirmMessage =
      'Removes every KRA assignment for this employee, across all cycles. '
      'Reviews that already carry scores are kept.';
  static const String kraUnassignSuccess = 'KRA unassigned.';
  static const String kraUnassignNone = 'No KRAs to unassign.';
  static const String kraUnassignFailed =
      'Could not unassign. Please try again.';

  /// Unassign ships in the same backend change as permanent delete, so it is
  /// absent from the same deployments. See [employeePurgeApiMissing].
  static const String kraUnassignApiMissing =
      'Unassigning KRAs is not available on this server yet. The API needs the '
      '/kra-assignments delete endpoints deployed. Nothing has changed.';

  /// Said when the assignment went but a scored review did not — a half-done
  /// state the user would otherwise find later on their own.
  static const String kraUnassignReviewKept =
      'KRA unassigned, but a review already in progress was kept. Reset or '
      'delete that review separately to remove it.';

  static String kraUnassignAllSuccess(int n) =>
      '${countOf(n, 'KRA', 'KRAs')} unassigned.';

  static const String employeesDeactivateBlockedReports =
      'Cannot delete: they still have direct reports. Move that team to '
      'another reporting manager first.';
  static const String employeesLoadMoreFailed =
      'Could not load more employees. Tap to retry.';

  // ───── Employee form ─────
  static const String employeeFormCreateTitle = 'Add Employee';
  static const String employeeFormEditTitle = 'Edit Employee';
  static const String employeeFormSectionBasics = 'Basic details';
  static const String employeeFormSectionEmployment = 'Employment';
  static const String employeeFormCode = 'Employee code';
  static const String employeeFormCodeHint = 'e.g. VIS-1042';
  static const String employeeFormFullName = 'Full name';
  static const String employeeFormEmail = 'Work email';
  static const String employeeFormRole = 'Role';
  static const String employeeFormDesignation = 'Designation';
  static const String employeeFormDesignationHint = 'Select designation';
  static const String employeeFormAccessRole = 'Access role';
  static const String employeeFormAccessRoleAuto = 'Auto (from designation)';
  static const String employeeFormAccessRoleMultiPending =
      'Only the first role will be saved — the API stores one role per person. '
      'Multiple roles need backend support.';
  static const String employeeFormAccessRoleHelp =
      'Controls permissions and which review seat this person holds. Leave on '
      'Auto unless someone needs access their job title does not imply.';
  static const String employeeFormDepartment = 'Department';
  static const String employeeFormProjectLocation = 'Project location';
  static const String employeeFormManager = 'Reporting manager';
  static const String employeeFormGrade = 'Grade';
  static const String employeeFormJoinedDate = 'Joining date';
  static const String employeeFormUnsavedTitle = 'Discard changes?';
  static const String employeeFormUnsavedMessage =
      'Your edits will be lost if you go back without saving.';
  static const String employeeFormSaved = 'Employee saved successfully.';
  static const String employeeFormCreated = 'Employee added successfully.';

  // ───── Employee detail ─────
  static const String employeeDetailTitle = 'Employee Details';
  static const String employeeDetailViewAssignments = 'View KRA Assignments';

  // ───── KRA templates ─────
  static const String kraTemplatesTitle = 'KRA Templates';
  static const String kraTemplatesEmptyTitle = 'No templates yet';
  static const String kraTemplatesEmptyMessage =
      'Create a template to standardise KRAs across a role.';
  static const String kraTemplatesEmptyCta = 'Create Template';
  static const String kraTemplatesItems = 'KRAs';
  static const String kraTemplatesCloneSuccess = 'Template duplicated.';

  // ── Duplicating a template ──
  //
  // The API requires a NAME for the copy and rejects a duplicate name with
  // 409, so the copy is named up front rather than silently suffixed. That
  // also matches what HR does next: a duplicate almost always exists to be
  // an exception for one employee, and wants saying so in its name.
  static const String kraTemplatesCloneTitle = 'Duplicate template';
  static const String kraTemplatesCloneMessage =
      'The copy keeps every KRA, weightage and reviewer of the original. '
      'Give it a name you will recognise.';
  static const String kraTemplatesCloneNameLabel = 'Name for the copy';
  static const String kraTemplatesCloneCta = 'Duplicate';
  static const String kraTemplatesCloneNameRequired = 'Enter a name.';

  /// [max] is the API's own cap (`kKraTemplateNameMaxLength`), passed in so
  /// this file stays free of feature imports and the two cannot drift.
  static String kraTemplatesCloneNameTooLong(int max) =>
      'Name is too long (max $max characters).';
  static const String kraTemplatesCloneNameTaken =
      'A template with that name already exists. Try another name.';
  static const String kraTemplatesDeleteSuccess = 'Template deleted.';
  static const String kraTemplatesDeleteConfirmTitle = 'Delete template?';
  static const String kraTemplatesDeleteConfirmMessage =
      'This will not affect existing assignments, but the template can no longer be used for new ones.';
  static const String kraTemplatesDeleteAllMenu = 'Delete all templates';
  static const String kraTemplatesDeleteAllConfirmTitle =
      'Delete all KRA templates?';
  static const String kraTemplatesDeleteAllConfirmMessage =
      'Permanently deletes every KRA template, including the default ones. '
      'Templates already used by existing reviews are protected by the '
      'backend and will be skipped.';
  static const String kraTemplatesDeleteAllCta = 'Delete all';
  static const String kraTemplatesDeleteAllResultTitle = 'Delete all templates';
  static const String kraTemplatesDeleteAllNone = 'No templates to delete.';
  static const String kraTemplatesArchiveConfirmTitle =
      'Archive this template?';
  static const String kraTemplatesArchiveCta = 'Archive instead';
  static const String kraTemplatesArchiveSuccess =
      'Template archived. It\'s hidden from lists and assignment, and its '
      'name can be reused.';
  static const String kraTemplatesItemInUseTitle = 'KRA in use';

  // ───── KRA template form ─────
  static const String kraItemDeleteConfirmTitle = 'Remove this KRA?';
  static const String kraItemDeleteConfirmMessage =
      'This KRA item will be removed from the template. Nothing is saved until you tap Save.';
  static const String kraTemplateFormCreateTitle = 'Create KRA Template';
  static const String kraTemplateFormEditTitle = 'Edit KRA Template';
  static const String kraTemplateFormName = 'Template name';
  static const String kraTemplateFormNameHint = 'e.g. Sales Manager — Q4';
  static const String kraTemplateFormRole = 'Applies to role';
  static const String kraTemplateFormDescription = 'Description (optional)';
  static const String kraTemplateFormItemsHeader = 'KRAs';
  static const String kraTemplateFormAddItem = 'Add KRA item';
  static const String kraTemplateFormItemName = 'KRA name';
  static const String kraTemplateFormItemDescription = 'Description';
  static const String kraTemplateFormItemTarget = 'Target';
  static const String kraTemplateFormItemTracking = 'Tracking method';
  static const String kraTemplateFormItemReviewer = 'Reviewed by';
  static const String kraTemplateFormItemWeightage = 'Weightage %';
  static const String kraTemplateFormSaved = 'Template saved.';
  static const String kraTemplateFormItemsRequired =
      'Add at least one KRA item.';
  static const String kraTemplateFormReviewerRequired =
      'Pick who reviews each KRA (Reporting Manager, HR or Accounts).';

  // ───── Weightage indicator ─────
  static const String weightageOf = 'of';
  static const String weightagePercentSuffix = '%';
  static const String weightageInvalidLabel = 'Total must equal 100%';
  static const String weightageValidLabel = 'Weightage balanced';

  // ───── Assign KRAs wizard ─────
  static const String kraAssignTitle = 'Assign KRAs';
  static const String kraAssignStep1 = 'Pick employees';
  static const String kraAssignStep2 = 'Pick template';
  static const String kraAssignStep3 = 'Review & confirm';
  static const String kraAssignStep1Hint =
      'Select one or more employees to receive these KRAs.';
  static const String kraAssignStep2Hint =
      'Choose a template — items and weightages will be snapshotted.';
  static const String kraAssignStep3Hint =
      'Confirm the assignment for the selected cycle.';
  static const String kraAssignNoTemplate = 'No matching templates found.';
  static const String kraAssignNoCycle = 'No active review cycle yet.';
  static const String kraAssignSuccessOne = 'KRAs assigned to 1 employee.';
  static const String kraAssignSuccessMany =
      'KRAs assigned to {count} employees.';
  static const String kraAssignSelectCycle = 'Cycle';

  // ───── Review cycles ─────
  static const String reviewCyclesTitle = 'Review Cycles';
  static const String reviewCyclesEmptyTitle = 'No review cycles yet';
  static const String reviewCyclesEmptyMessage =
      'Create your first cycle to start the quarterly review workflow.';
  static const String reviewCyclesEmptyCta = 'New Review Cycle';
  static const String reviewCyclesActivate = 'Activate';
  static const String reviewCyclesClose = 'Close cycle';
  // Admin-only bulk delete (deletes every cycle, including active ones).
  static const String reviewCyclesDeleteAllTooltip = 'Delete all cycles';
  static const String reviewCyclesDeleteAllTitle = 'Delete ALL review cycles?';
  static const String reviewCyclesDeleteAllMessage =
      'Permanently removes every review cycle — including any that are '
      'active — along with all assignments and reviews tied to them. This '
      'cannot be undone.';
  static const String reviewCyclesDeleteAllConfirm = 'Delete all';
  static const String reviewCyclesActivateConfirmTitle = 'Activate this cycle?';
  static const String reviewCyclesActivateConfirmMessage =
      'Employees will be able to start self-rating once this cycle is active.';
  static const String reviewCyclesCloseConfirmTitle = 'Close this cycle?';
  static const String reviewCyclesCloseConfirmMessage =
      'Closed cycles are read-only. You will need to create a new cycle for the next quarter.';
  static const String reviewCyclesActivateSuccess = 'Cycle activated.';
  static const String reviewCyclesActivateFailed =
      'Could not activate cycle. Please try again.';
  static const String reviewCyclesCloseSuccess = 'Cycle closed.';
  static const String reviewCyclesCloseFailed =
      'Could not close cycle. Please try again.';

  // ───── Review cycle form ─────
  static const String reviewCycleFormCreateTitle = 'New Review Cycle';
  static const String reviewCycleFormEditTitle = 'Edit Review Cycle';
  static const String reviewCycleFormName = 'Cycle name';
  static const String reviewCycleFormNameHint = 'e.g. Q4 FY 2025-26';
  static const String reviewCycleFormStartDate = 'Start date';
  static const String reviewCycleFormEndDate = 'End date';
  static const String reviewCycleFormSelfRating = 'Self-rating deadline';
  static const String reviewCycleFormManagerReview = 'Manager review deadline';
  static const String reviewCycleFormOpsScoring = 'Ops scoring deadline';
  static const String reviewCycleFormFinanceScoring =
      'Finance scoring deadline';
  static const String reviewCycleFormDateOrder =
      'End date must be on or after start date.';
  static const String reviewCycleFormSaved = 'Review cycle saved.';

  // ───── Performance incentives (per employee) ─────
  static const String employeeFormIncentiveSection = 'Performance incentive';
  static const String employeeFormMonthlyIncentive = 'Monthly incentive amount';
  static const String employeeFormMonthlyIncentiveHint =
      'e.g. 5000 — leave blank to use the org default';
  static const String employeeDetailIncentiveTitle = 'Performance incentive';
  static const String employeeDetailMonthlyIncentive = 'Monthly incentive';
  static const String employeeDetailIncentiveNotSet = 'Not set (org default)';

  // Assign-from-detail quick action
  static const String employeeIncentiveSetCta = 'Set';
  static const String employeeIncentiveEditCta = 'Edit';
  static const String employeeIncentiveSheetTitle =
      'Assign performance incentive';
  static const String employeeIncentiveClear = 'Clear override';
  static const String employeeIncentiveSaved = 'Performance incentive updated.';

  // ───── Reports placeholder ─────
  static const String hrReportsTitle = 'Reports';
  static const String hrReportsComingSoonTitle = 'Reports — coming soon';
  static const String hrReportsComingSoonMessage =
      'Quarterly payout, score distribution, and exports will land in Step 7.';

  // ───── Dialogs / generic ─────
  static const String dialogYes = 'Yes';
  static const String dialogNo = 'No';
  static const String snackbarRetry = 'Retry';

  // ───── HR Drawer ─────
  static const String hrDrawerLocations = 'Locations';
  static const String hrDrawerAssignKras = 'Assign KRAs';
  static const String hrDrawerProfile = 'Profile';

  // ───── Locations ─────
  /// A 404 on an employee, which after an organization switch is isolation
  /// working rather than a failure: the app keeps each tab's navigation stack
  /// alive, so a detail screen opened before the switch survives it and then
  /// refetches against the new tenant, where that person does not exist.
  static const String employeeNotInThisOrg =
      'This employee is not in the organization you are currently viewing. '
      'They may belong to another organization, or have been removed.';

  // Choosing a new employee's organization. Super admin only, create only.
  static const String employeeFormOrgLabel = 'Organization';
  static const String employeeFormOrgDefault =
      'The organization I am signed in to';
  static const String employeeFormOrgHelp =
      'Which organization this employee belongs to. They will only see that '
      'organization\'s KRAs, reviews and colleagues.';

  // Moving an existing employee. A named migration, not an edit — see
  // EmployeeRepository.transfer.
  static const String employeeFormMoveAction = 'Move to another organization';
  static const String employeeFormMoveTitle = 'Move this employee?';
  static const String employeeFormMoveMessage =
      'They will belong to the organization you pick, and their KRA '
      'assignments move with them. Their reporting manager and location are '
      'cleared, because both belong to the organization they are leaving — '
      'set them again afterwards.';
  static const String employeeFormMoveConfirm = 'Move';
  static const String employeeFormMoveDone = 'Employee moved.';
  static const String employeeFormMoveFailed = 'Could not move:';
  static const String employeeFormMovePick = 'Move to';

  /// The 409. Review history is owned by the organization that ran the review
  /// cycle — kra.reviews has no organization column — so it cannot follow the
  /// employee, and the server refuses rather than detaching it silently.
  static const String employeeFormMoveBlocked =
      'This employee has review history, which belongs to the organization '
      'that ran those reviews and cannot move with them. Nothing was changed. '
      'Create a new account in the other organization instead.';

  /// Edit mode. Says WHY rather than showing a disabled control that looks as
  /// though it might work — the server does not accept the field on update.
  static const String employeeFormOrgLockedOnEdit =
      'An employee\'s organization is set when the account is created and '
      'cannot be changed here. Their reviews, KRA assignments, manager and '
      'location all belong to that organization, so moving them would leave '
      'that history behind.';

  // ── Organizations (tenants) — super admin only ────────────────────────────
  static const String orgTitle = 'Organizations';
  static const String orgSubtitle =
      'Each organization is a separate workspace. Its employees, KRA '
      'templates, locations and reviews are visible only inside it.';
  static const String orgAdd = 'New organization';
  static const String orgEdit = 'Edit organization';
  static const String orgSearchHint = 'Search by name or slug';
  static const String orgNameLabel = 'Name';
  static const String orgNameHint = 'e.g. Vistar Logitek North';
  static const String orgSlugLabel = 'Slug';
  static const String orgSlugHint = 'e.g. vistar-logitek-north';
  static const String orgSlugHelp =
      'Lowercase letters, digits and single hyphens. Must be unique and '
      'cannot be reused by another organization.';
  static const String orgSlugInvalid =
      'Use lowercase letters, digits and single hyphens only.';
  static const String orgLogoLabel = 'Logo URL (optional)';
  static const String orgNameRequired = 'Please enter a name.';
  static const String orgSlugRequired = 'Please enter a slug.';
  static const String orgSlugTaken =
      'That slug is already used by another organization.';
  static const String orgCreated = 'Organization created.';
  static const String orgUpdated = 'Organization updated.';
  static const String orgEmpty = 'No organizations yet';
  static const String orgEmptyBody =
      'Create one to separate a set of employees, templates and reviews '
      'from the rest.';
  static const String orgCurrentBadge = 'Current';

  // Per-organization review pipeline. Existing organizations stay on the
  // standard flow; this only lets a super admin opt one out.
  static const String orgFlowLabel = 'Review flow';
  static const String orgFlowHelp =
      'Who enters ratings for this organization. Existing organizations use '
      'the standard flow; changing this does not alter reviews already in '
      'progress.';

  /// Employee count on a tenant card. Reads "1 employee" / "12 employees",
  /// and "Not counted" when the payload omitted the figure — an uncounted
  /// organization must not render identically to an empty one.
  static String orgEmployeeCount(int? n) {
    if (n == null) return 'Not counted';
    if (n == 0) return 'No employees';
    return n == 1 ? '1 employee' : '$n employees';
  }

  // Switching tenant. The organization lives in the JWT, so this re-issues
  // the caller's tokens rather than filtering the current view.
  static const String orgSwitchAction = 'Switch to this organization';
  static const String orgViewPeople = 'View employees';

  /// Tapping a tenant card. Says what will happen to the whole session,
  /// because switching is not a filter — it re-issues the caller's token, so
  /// every screen follows.
  static const String orgOpenTitle = 'Open this organization?';
  static const String orgOpenMessage =
      'You will be switched into this organization and taken to its employee '
      'list. Everything in the app — employees, KRA templates, reviews — will '
      'be its data until you switch again.';
  static const String orgOpenConfirm = 'Open';
  static const String orgSwitchTitle = 'Switch organization?';
  static const String orgSwitchMessage =
      'You will be signed in against this organization instead. Everything '
      'you see — employees, templates, reviews — will be its data, and '
      'anything you create will belong to it.';
  static const String orgSwitchConfirm = 'Switch';
  static const String orgSwitchDone = 'Switched organization.';
  static const String orgSwitchFailed = 'Could not switch organization:';
  static const String orgAlreadyCurrent =
      'You are already working in this organization.';

  /// Shown when the endpoints are missing — the client ships ahead of the
  /// server here, so a 404 is a deployment state, not a bug worth a raw error.
  static const String orgApiMissing =
      'Organization management is not available on this server yet. The API '
      'needs the /organizations endpoints deployed.';

  // ── Rating access — super admin ───────────────────────────────────────────
  // When each rating stage of a month accepts entries, per organization, and
  // the super admin's overrides of that (docs/RATING_ACCESS.md §4.3).
  static const String ratingAccessTitle = 'Rating access';
  static const String ratingAccessIntro =
      'Each stage closes at its own deadline in the month after the one being '
      'rated. Open a stage to let its raters rate and edit past the deadline, '
      'or close it early.';
  static String ratingAccessRatedDuring(String month) => 'Rated during $month';
  static const String ratingAccessLocked =
      'Only a super admin can change rating access.';
  static const String ratingAccessApiMissing =
      'Rating access is not available on this server yet. The API needs the '
      'rating-access endpoints deployed.';
  static const String ratingAccessLoadFailed = 'Could not load rating access';
  static const String ratingAccessOrgNotFound =
      'This organisation was not found. It may have been removed or the link '
      'is wrong.';
  static String ratingAccessNothingToExtend(String date) =>
      'Every stage is already open until $date by its own deadline — nothing '
      'to reopen.';
  static const String ratingAccessNoStages =
      'This month has no rating stages to show.';
  static const String ratingAccessWorking = 'Updating rating access';
  static const String ratingAccessLoading = 'Loading rating access';

  // Stages, named for the seat that rates them — the names the server uses in
  // its refusals. Under administrators-only the reporting-manager seat is
  // management, rating the KRAs that HR and Accounts do not.
  static const String ratingAccessStageSelf = 'Self-rating';
  static const String ratingAccessStageReportingManager =
      'Reporting-manager rating';
  static const String ratingAccessStageManagementRating = 'Management rating';
  static const String ratingAccessStageHr = 'HR rating';
  static const String ratingAccessStageAccounts = 'Accounts rating';
  static const String ratingAccessStageManagementReview = 'Management review';
  static const String ratingAccessSeatSelf =
      'The employee rates their own KRAs.';
  static const String ratingAccessSeatReportingManager =
      'The reporting manager rates the KRAs assigned to them.';
  static const String ratingAccessSeatManagementRating =
      'Management rates the KRAs that HR and Accounts do not.';
  static const String ratingAccessSeatHr = 'HR rates the KRAs assigned to HR.';
  static const String ratingAccessSeatAccounts =
      'Accounts rates the KRAs assigned to Accounts.';
  static const String ratingAccessSeatManagementReview =
      'Management signs off the month.';

  // Status lines, derived only from the window the server resolved.
  static String ratingAccessStatusDeadlineOpen(String date) =>
      'Open until $date · deadline';
  static String ratingAccessStatusDeadlineClosed(String date) =>
      'Closed on $date · deadline';
  static const String ratingAccessStatusOpenNoEnd = 'Open · no end date';
  static String ratingAccessStatusOpens(String date) => 'Opens $date';
  static String ratingAccessStatusOpensReopenedUntil(
          String opens, String until) =>
      'Opens $opens · reopened until $until';
  static String ratingAccessStatusOpensReopenedNoEnd(String opens) =>
      'Opens $opens · reopened, no end date';
  static String ratingAccessStatusReopenedUntil(String date) =>
      'Reopened until $date';
  static const String ratingAccessStatusReopenedNoEnd =
      'Reopened · no end date';
  static String ratingAccessStatusReopenEnded(String date) =>
      'Closed on $date · reopen ended';
  static const String ratingAccessStatusClosedByAdmin = 'Closed by super admin';

  // The override behind a status.
  static String ratingAccessReason(String reason) => 'Reason: $reason';
  static String ratingAccessUpdatedBy(String name, String date) =>
      'by $name · $date';
  static String ratingAccessUpdatedByName(String name) => 'by $name';
  static String ratingAccessUpdatedOn(String date) => 'Updated $date';
  static const String ratingAccessOverrideInert =
      'This override ends on or before the deadline, so the deadline applies.';
  static const String ratingAccessNotInFlow = 'Not in this flow';

  // Actions.
  static const String ratingAccessActionOpenUntil = 'Open until…';
  static const String ratingAccessActionClose = 'Close now';
  static const String ratingAccessActionUseDeadline = 'Use deadline';
  static const String ratingAccessActionOpenAll = 'Open all stages until…';
  static const String ratingAccessActionResetAll = 'Use deadline for all';

  // The open sheet. Opening is rate AND edit, which is worth saying where the
  // decision is made: ratings already given become changeable too.
  static String ratingAccessOpenTitle(String stage) => 'Open $stage until…';
  static String ratingAccessOpenAllSubtitle(String month, int count) =>
      '$month · ${count == 1 ? '1 stage' : '$count stages'}';
  static const String ratingAccessNoEndDate = 'No end date';
  static const String ratingAccessNoEndDateHelp =
      'Stays open until you close it or put it back on its deadline.';
  static const String ratingAccessEndDateLabel = 'Open until the end of';
  static const String ratingAccessPickDate = 'Last day open';
  static const String ratingAccessReasonLabel = 'Reason (optional)';
  static const String ratingAccessReasonHint =
      'e.g. July ratings still pending';
  static const String ratingAccessOpenHelp =
      'Opening means rate and edit: ratings already given can be changed '
      'until the stage closes. It closes at the end of the chosen day, India '
      'time.';
  static const String ratingAccessOpenConfirm = 'Open';

  // Confirmations.
  static String ratingAccessCloseTitle(String stage, String month) =>
      'Close $stage for $month?';
  static const String ratingAccessCloseMessage =
      'Nobody can enter or change ratings at this stage until you open it '
      'again, even before its deadline.';
  static String ratingAccessUseDeadlineTitle(String stage) =>
      'Put $stage back on its deadline?';
  static String ratingAccessUseDeadlineMessage(String date) =>
      'The override is removed and the stage follows its deadline, $date, '
      'again. If that has passed, the stage closes.';
  static const String ratingAccessUseDeadlineMessageNoDate =
      'The override is removed and the stage follows its deadline again. If '
      'that has passed, the stage closes.';
  static const String ratingAccessResetAllTitle =
      'Use the deadline for every stage?';
  static String ratingAccessResetAllMessage(String month) =>
      'Every override for $month is removed and each stage follows its own '
      'deadline again. Stages whose deadline has passed close.';

  // Results.
  static String ratingAccessOpenedUntil(String stage, String date) =>
      '$stage reopened until $date.';
  static String ratingAccessOpenedNoEnd(String stage) =>
      '$stage reopened with no end date.';
  static String ratingAccessClosedDone(String stage) => '$stage closed.';
  static String ratingAccessDeadlineRestored(String stage) =>
      '$stage is back on its deadline.';
  static String ratingAccessAllOpenedUntil(String date) =>
      'All stages reopened until $date.';
  static const String ratingAccessAllOpenedNoEnd =
      'All stages reopened with no end date.';
  static const String ratingAccessAllDeadlineRestored =
      'Every stage is back on its deadline.';
  static String ratingAccessSaveFailed(String reason) =>
      'Could not update rating access. $reason';

  // History.
  static const String ratingAccessHistoryTitle = 'Override history';
  static const String ratingAccessHistorySubtitle =
      'Every override this organization holds, newest first. Tap one to open '
      'its month.';
  static const String ratingAccessHistoryEmptyTitle = 'No overrides yet';
  static const String ratingAccessHistoryEmptyBody =
      'Every stage follows its own deadline. Overrides you set appear here.';
  static const String ratingAccessHistoryLoadFailed =
      'Could not load the override history.';
  static String ratingAccessHistoryRowTitle(String stage, String month) =>
      '$stage · $month';
  static String ratingAccessOverrideOpenUntil(String date) =>
      'Open until $date';
  static String ratingAccessOverrideOpenEnded(String date) =>
      'Open until $date · ended';
  static const String ratingAccessOverrideOpenNoEnd = 'Open · no end date';
  static const String ratingAccessOverrideClosed = 'Closed';

  static const String locationsTitle = 'Locations';
  static const String locationsEmptyTitle = 'No locations yet';
  static const String locationsEmptyMessage =
      'Add a project location to assign employees and KRAs.';
  static const String locationsEmptyCta = 'Add Location';
  static const String locationFormCreateTitle = 'Add Location';
  static const String locationFormEditTitle = 'Edit Location';
  static const String locationFormName = 'Location name';
  static const String locationFormCode = 'Location code';
  static const String locationFormCity = 'City';
  static const String locationFormState = 'State';
  static const String locationFormAddress = 'Address';
  static const String locationFormCustomer = 'Customer';
  static const String locationDeleteConfirmTitle = 'Delete location?';
  static const String locationDeleteConfirmMessage =
      'Employees assigned here will need to be reassigned.';
  static const String locationDeleteSuccess = 'Location deleted.';
  static const String locationSaved = 'Location saved.';

  // ───── Audit Log ─────
  static const String auditLogTitle = 'Audit Log';
  static const String auditLogEmptyTitle = 'No audit entries';
  static const String auditLogEmptyMessage =
      'Changes made in the system will appear here.';
  static const String auditLogFilterActor = 'Actor';
  static const String auditLogFilterAction = 'Action';
  static const String auditLogFilterEntityType = 'Entity type';
  static const String auditLogFilterDateRange = 'Date range';
  static const String auditLogExportComingSoon = 'Export is coming in Step 7.';
  static const String auditLogViewDiff = 'View diff';

  // ───── HR Admin role-guard ─────
  static const String hrAdminOnlyMessage =
      'This section is only available to HR Admins.';

  // ───── KPI / Dashboard extras ─────
  static const String hrKpiActiveEmployees = 'Active Employees';

  /// Coverage, not a headcount: how many active employees hold KRAs for the
  /// cycle under review. "of" rather than "/" because the two numbers are not
  /// a fraction to be read as a ratio — the second is the population, and the
  /// gap between them is people who will generate no review and earn no
  /// incentive.
  static const String hrKpiAssignedEmployees = 'KRAs Assigned';
  static String hrKpiAssignedOf(int assigned, int active) =>
      '$assigned of $active';
  static const String hrKpiPendingReviews = 'Pending Reviews';
  static const String hrKpiQuarterPayout = 'Incentive Payout';
  static const String hrKpiCompletion = 'Completion';
  static const String hrPipelineTitle = 'Review Pipeline';
  static const String hrActionItemsTitle = 'Needs your attention';
  static const String hrAllCaughtUp = 'All caught up! 🎉';
  static const String hrHeatmapTitle = 'Location Heatmap';
  static const String hrRecentActivityTitle = 'Recent Activity';
  static const String hrOverdue = 'OVERDUE';

  // ─────────────────────────────────────────────────────────────────
  // Employee Module
  // ─────────────────────────────────────────────────────────────────

  // ───── Employee shell / bottom nav ─────
  static const String employeeShellHome = 'Home';
  static const String employeeShellSelfRate = 'Self-Rate';
  static const String employeeShellReviews = 'Reviews';
  static const String employeeShellHistory = 'History';
  static const String employeeShellProfile = 'Profile';

  // ───── Greeting ─────
  static const String greetingMorning = 'Good morning';
  static const String greetingAfternoon = 'Good afternoon';
  static const String greetingEvening = 'Good evening';
  static const String greetingNight = 'Good night';

  /// The time-of-day greeting for [hour] (0–23) — one source for every
  /// dashboard's header so the thresholds never drift apart.
  static String greetingForHour(int hour) {
    if (hour < 12) return greetingMorning;
    if (hour < 17) return greetingAfternoon;
    if (hour < 21) return greetingEvening;
    return greetingNight;
  }

  // ───── Home — current month card ─────
  static const String homeCurrentMonthTitle = 'Current month';
  static const String homeCurrentMonthSelfPending = 'Self-rating pending';
  static const String homeCurrentMonthSelfRated =
      'Self-submitted • Awaiting manager';
  static const String homeCurrentMonthManagerReviewed = 'Manager reviewed';
  static const String homeCurrentMonthFinalized = 'Finalized';
  static const String homeCurrentMonthStartRating = 'Start rating →';
  static const String homeCurrentMonthViewSubmission = 'View my submission';
  static const String homeCurrentMonthViewDetails = 'View details';
  static const String homeNoActiveCycleTitle = 'No active review';
  static const String homeNoActiveCycleMessage =
      'Your HR team hasn\'t started this month\'s review yet. Check back soon.';

  // ───── Home — KRAs summary ─────
  static const String homeMyKrasTitle = 'My KRAs';
  static const String homeMyKrasViewAll = 'View all';
  static const String homeMyKrasEmpty = 'No KRAs assigned yet. Contact HR.';
  static const String homeMyKrasItemsCountSingular = '1 item';
  // Plural form composed at the call-site: "$count items"

  // ───── Home — history strip ─────
  static const String homeHistoryStripTitle = 'Recent months';
  static const String homeHistoryStripPending = 'Pending';

  // ───── Home — incentive snapshot ─────
  static const String homeIncentiveTitle = 'My incentive this month';
  static const String homeIncentiveCaption =
      'Based on finalized reviews. Subject to change.';
  static const String homeIncentiveOf = 'of';

  // ───── Monthly reviews (new pipeline) ─────
  static const String monthlyReviewsTitleSelf = 'My Monthly Reviews';
  static const String monthlyReviewsTitleTeam = 'Team Monthly Reviews';
  static const String monthlyReviewsTitleAll = 'Monthly Reviews';
  static const String monthlyReviewsNavPreview = 'Monthly Reviews (preview)';
  static const String monthlyReviewsEmpty = 'No reviews for this month.';
  static const String monthlyReviewsSearchHint = 'Search by name or code';
  static const String monthlyReviewsNoMatch = 'No reviews match your search.';
  static const String monthlyReviewsFilterAll = 'All';
  static const String monthlyReviewsFilterMine = 'Awaiting my review';
  static const String monthlyReviewsNoneAwaiting =
      'Nothing is awaiting your review right now.';
  static const String monthlyReviewsNeedsYou = 'Needs you';
  static const String monthlyReviewsWaitingOn = 'Waiting on';
  static const String monthlyReviewStageDone = 'Done';
  static const String monthlyReviewSubmit = 'Submit rating';
  static const String monthlyReviewApprove = 'Approve';
  static const String monthlyReviewReturn = 'Return for rework';
  static const String monthlyReviewCommentLabel = 'Comment (optional)';
  static const String monthlyReviewScoreHint = 'Score';
  static const String monthlyReviewRemarkHint = 'Remark (optional)';
  static const String monthlyReviewSubmitted = 'Rating submitted.';
  static const String monthlyReviewApproved = 'Approved — sent to payout.';
  static const String monthlyReviewReturned =
      'Returned to the reporting manager.';

  /// Shown per month in the review lists once its quarter was settled.
  /// A read-out only: months are paid as a quarter, from the sheet's
  /// payout card, never one at a time.
  static const String monthlyReviewPaidBadge = 'Paid';
  // ───── Why an incentive cannot be paid yet ─────
  //
  // The payout control used to vanish whenever a condition was unmet, so "not
  // payable yet" and "this app cannot mark incentives paid" looked identical.
  // Each line names the blocker AND what clears it, because the person reading
  // it is usually not the person who can clear it — Accounts waits on
  // management, not on itself.
  //
  // Each takes the MONTH that is blocking: the incentive is paid per quarter,
  // so "this month is still running" is useless when three were asked about.
  // The month reads "September 2026", the same way the server names it in its
  // own refusals, so a client block and a server block are one sentence.
  static String quarterPayoutMonthNotEnded(String month) =>
      '$month is still running. The quarter can be paid once every month in '
      'it is over and management has signed it off.';
  static String quarterPayoutManagementNotDone(String month) =>
      'Waiting on the management review for $month. The quarter can be paid '
      'once management has rated every KRA and signed each month off.';
  static String quarterPayoutNotSignedOff(String month) =>
      'Management has not signed $month off yet (Save & Lock). The quarter '
      'can be paid after that.';

  // ───── Settling a quarter ─────
  static const String quarterPayoutMarkPaid = 'Mark quarter paid';
  static const String quarterPayoutPaidBadge = 'Paid';
  static const String quarterPayoutConfirmTitle = 'Mark this quarter paid?';
  static const String quarterPayoutConfirmMessage =
      'Confirm the quarter\'s incentive has been settled. Every month in the '
      'quarter is marked paid together, and this cannot be undone.';
  static const String quarterPayoutDone = 'Quarter marked as paid.';
  static const String quarterPayoutFailed =
      'Could not mark the quarter paid. Please try again.';

  /// Printed under the amount so the figure can be checked by hand. The
  /// wording is the rule: each month at its OWN incentive and its OWN final
  /// score, added up — not a quarter average against one month's ceiling.
  static const String quarterPayoutFormula =
      'Payout = each month\'s incentive × that month\'s final average, added '
      'up. Only management ratings count; a KRA management has not rated '
      'counts as 0.';

  static const String monthlyReviewActionFailed =
      'Could not complete the action. Please try again.';
  static const String monthlyReviewProjectedPayout = 'Projected payout';
  static const String monthlyReviewEligible = 'Eligible amount';

  // ───── Performance Incentive Sheet (quarterly report) ─────
  static const String perfIncentiveTitle = 'Performance Incentive Sheet';
  static const String perfIncentiveSubtitle =
      'Quarterly performance-incentive report — every employee, all months.';
  static const String perfIncentiveReadOnly =
      'Read only · quarterly performance-incentive report';
  static const String perfIncentiveExport = 'Export to Excel';
  static const String perfIncentiveExported =
      'Exported — opens as a branded Excel document.';
  static const String perfIncentiveExportNothing = 'Nothing to export yet.';
  static const String perfIncentiveExportUnsupported =
      'Export/download is only available in the web app.';

  // ── KRA rating report (Reports → KRA rating report) ──
  static const String ratingReportTitle = 'KRA rating report';
  static const String ratingReportSubtitle =
      'Download Excel or PDF of employees\' KRA ratings — choose the '
      'employees, months and ratings.';
  static const String ratingReportIntro =
      'Choose who, which months and which ratings, then download. Excel has a '
      'summary sheet (one row per employee and month) and a KRA details sheet '
      '(every KRA with each rating and remark). PDF has one section per '
      'employee with a KRA table for each month.';
  static const String ratingReportAllHint =
      'Every active employee of the organisation who has a review in the '
      'chosen months.';
  static const String ratingReportExcelHint =
      'Best for filtering, sorting and further calculation.';
  static const String ratingReportPdfHint =
      'Best for printing or sharing — one section per employee.';
  static const String ratingReportNeedMonth = 'Choose at least one month.';
  static const String ratingReportTooManyMonths = 'Choose 24 months or fewer.';
  static const String ratingReportNeedRating = 'Choose at least one rating.';
  static const String ratingReportNeedEmployee =
      'Choose at least one employee, or switch to All employees.';
  static const String ratingReportPreparing = 'Preparing report…';
  static const String ratingReportNothing =
      'No KRA reviews for the selected employees and months.';
  static const String ratingReportFailed =
      'Could not prepare the report. Please try again.';
  static const String ratingReportEmployeesFailed =
      'Could not load the employee list.';
  static String ratingReportDone(String file, int employees, int reviews) =>
      'Downloaded $file — $employees employee${employees == 1 ? '' : 's'}, '
      '$reviews monthly review${reviews == 1 ? '' : 's'}.';
  static const String perfIncentiveEmpty =
      'No reviews have been generated for this quarter yet.';
  static const String perfIncColSrNo = 'Sr';
  static const String perfIncColCode = 'EMP Code';
  static const String perfIncColName = 'Name of Employee';
  static const String perfIncColAmount = 'Incentive\nAmount';
  static const String perfIncColLocation = 'Project\nLocation';
  static const String perfIncColTotal = 'Total';
  static const String perfIncColFixed = 'Qtr Fixed\nIncentive';
  static const String perfIncColPayable = 'Payable\nIncentive';
  static const String perfIncColRemark = 'Remark';

  // ───── Theme ─────
  static const String themeSwitchToLight = 'Switch to light mode';
  static const String themeSwitchToDark = 'Switch to dark mode';
  static const String themeAppearance = 'Appearance';

  // ───── Self-Rate ─────
  static const String selfRateTitle = 'Rate yourself';
  static const String selfRateLiveTotal = 'Current total';
  static const String selfRateReviewCta = 'Review →';
  static const String selfRateMissingScore = 'Score required';
  static const String selfRateReasonLabel = 'Reason for your rating';
  static const String selfRateReasonHint =
      'Explain why you gave this score (200 chars max)';

  // ───── Self-rate attachment (proof) ─────
  static const String selfRateAttachmentLabel = 'Proof / attachment';
  static const String selfRateAttachmentAdd = 'Attach proof';
  static const String selfRateAttachmentReplace = 'Replace';
  static const String selfRateAttachmentRemoveTooltip = 'Remove attachment';
  static const String selfRateAttachmentPendingNote =
      'Saved with your draft. Upload to the server is coming soon.';
  static const String selfRateOverallCommentLabel =
      'Overall comment for the month';
  static const String selfRateScoreOutOfRange =
      'Score must be between 0 and the item\'s maximum.';
  static const String selfRateScoreRequired =
      'Please rate every KRA before submitting.';
  static const String selfRateUnsavedTitle = 'Unsaved changes';
  static const String selfRateUnsavedMessage =
      'You have unsaved changes. Leaving now will discard them.';
  static const String selfRateUnsavedSave = 'Save draft';
  static const String selfRateUnsavedDiscard = 'Discard';
  static const String commonKeepEditing = 'Keep editing';
  static const String selfRateResumeTitle = 'Resume your draft?';
  static const String selfRateResumeMessage =
      'You started rating earlier. Continue where you left off?';
  static const String selfRateResumeContinue = 'Continue';
  static const String selfRateResumeStartFresh = 'Start fresh';
  static const String selfRateConfirmTitle = 'Submit final rating?';
  static const String selfRateConfirmMessage =
      'Once submitted, you cannot change this until the manager reviews.';
  static const String selfRateConfirmSubmit = 'Submit final';
  static const String selfRateBackToEdit = 'Back to edit';
  static const String selfRateSubmitButton = 'Submit final';
  static const String selfRateSubmitting = 'Submitting…';
  static const String selfRateSuccessTitle = 'Submitted!';
  static const String selfRateSuccessSubtitle = 'Your manager will review by';
  static const String selfRateSuccessTotalLabel = 'Total submitted';
  static const String selfRateViewSubmission = 'View submission';
  static const String selfRateBackToHome = 'Back to home';
  static const String selfRateGoToHistory = 'Go to History';
  static const String selfRateLockedTitle = 'Submission locked';
  static const String selfRateLockedAwaitingManager = 'Awaiting manager review';
  static const String selfRateLockedPeriodClosed = 'Self-rating period closed';
  static const String selfRateLockedSubmittedOn = 'You submitted on';
  static const String selfRateLockedClosedOn = 'Self-rating period closed on';
  static const String selfRateOfflineTooltip = 'Internet required to submit';
  static const String selfRateDescriptionToggleShow = 'Show description';
  static const String selfRateDescriptionToggleHide = 'Hide description';
  static const String selfRateTargetLabel = 'Target';
  static const String selfRateTrackingLabel = 'Tracking';
  static const String selfRateCharCount = 'characters';

  // ───── Self-Rate server error mappings ─────
  static const String selfRateErrorAlreadyRated =
      'This review has already been submitted.';
  static const String selfRateErrorMonthLocked =
      'This month is locked. Please contact HR.';
  static const String selfRateErrorDeadlinePassed =
      'Self-rating period has closed for this month.';
  static const String selfRateErrorScoreOutOfRange =
      'One or more scores are outside the allowed range.';
  static const String selfRateErrorIncompleteScores =
      'Please rate every KRA before submitting.';

  // ───── History ─────
  static const String historyTitle = 'My reviews';
  static const String historyFilterAll = 'All';
  static const String historyFilterPending = 'Pending';
  static const String historyFilterFinalized = 'Finalized';
  static const String historyEmptyTitle = 'No reviews yet';
  static const String historyEmptyMessage =
      'Once a cycle is finalized, your monthly reviews will appear here.';
  static const String historyScoreSelf = 'Self';
  static const String historyScoreManager = 'Manager';
  static const String historyScoreOps = 'Ops';
  static const String historyScoreFinance = 'Finance';
  static const String historyScoreFinal = 'Final';
  static const String historyScoreNotApplicable = '—';
  static const String historyEarnedLabel = 'Earned';
  static const String historyDetailTotalRow = 'Total';
  static const String historyDetailIncentiveLabel = 'Incentive earned';
  static const String historyDetailEditSubmission = 'Edit submission';
  static const String historyDetailNoComment = 'No comment';
  static const String historyDetailCycleFilter = 'Cycle';
  static const String historyTimelineDraft = 'Draft';
  static const String historyTimelineSelfRated = 'Self-rated';
  static const String historyTimelineManagerReviewed = 'Manager';
  static const String historyTimelineOpsScored = 'Ops';
  static const String historyTimelineFinanceScored = 'Finance';
  static const String historyTimelineFinalized = 'Finalized';

  // ───── Profile ─────
  static const String profileTitle = 'My profile';
  static const String profileSectionContact = 'Contact';
  static const String profileSectionReporting = 'Reporting';
  static const String profileSectionDefaults = 'Defaults';
  static const String profileFieldEmail = 'Email';
  static const String profileFieldPhone = 'Phone';
  static const String profileFieldGrade = 'Grade';
  static const String profileFieldEmployeeCode = 'Employee code';
  static const String profileFieldRole = 'Role';
  static const String profileFieldDepartment = 'Department';
  static const String profileFieldLocation = 'Location';
  static const String profileFieldManager = 'Manager';
  static const String profileFieldDefaultTemplate = 'Default template';
  static const String profileFieldMonthlyIncentive = 'Monthly incentive';
  static const String profileEditTitle = 'Edit profile';
  static const String profileEditPhotoLabel = 'Profile photo';
  static const String profileEditPhotoComingSoon = 'Coming soon';
  static const String profileEditPhoneInvalid =
      'Please enter a valid 10-digit phone number.';
  static const String profileEditSaved = 'Profile updated.';
  static const String profileLogout = 'Log out';
  static const String profileLogoutConfirmTitle = 'Log out?';
  static const String profileLogoutConfirmMessage =
      'You\'ll need to sign in again on next launch.';
  static const String profileViewReportingTree = 'View reporting tree';
  static const String profileReportingTreeTitle = 'Reporting tree';
  static const String profileReportingTreeMyManager = 'My manager';
  static const String profileReportingTreeMyReports = 'My reports';
  static const String profileReportingTreeNoManager =
      'You don\'t have a manager assigned.';
  static const String profileReportingTreeNoReports = 'No one reports to you.';

  // ───── Empty / shared ─────
  static const String emptyDashboardTitle = 'Nothing to show yet';
  static const String emptyDashboardMessage =
      'Once your HR team activates a cycle, your dashboard will populate here.';

  // ─────────────────────────────────────────────────────────────────
  // Manager Module
  // ─────────────────────────────────────────────────────────────────

  // ───── Mode switcher ─────
  static const String managerModeMyTeam = 'My Team';
  static const String managerModeMyReview = 'My Review';

  // ───── Bottom nav — My Team ─────
  static const String managerTeamNavDashboard = 'Dashboard';
  static const String managerTeamNavReviews = 'Reviews';
  static const String managerTeamNavTeam = 'Team';
  static const String managerTeamNavHistory = 'History';
  static const String managerTeamNavProfile = 'Profile';

  // ───── Dashboard ─────
  static const String managerDashboardTitle = 'Manager dashboard';
  static const String managerDashboardStatTotal = 'Total reports';
  static const String managerDashboardStatPending = 'Pending my review';
  static const String managerDashboardStatCompleted = 'Completed this month';
  static const String managerDashboardStatOverdue = 'Overdue';
  static const String managerDashboardPendingTitle = 'Awaiting your review';
  static const String managerDashboardAllCaughtUp = 'All caught up! 🎉';
  static const String managerDashboardViewAll = 'View all';
  static const String managerDashboardSubmittedAgo = 'submitted';
  static const String managerDashboardTrendTitle = 'Last cycle highlights';
  static const String managerDashboardTrendAverage = 'Average team score';
  static const String managerDashboardTrendHighest = 'Highest';
  static const String managerDashboardTrendLowest = 'Lowest';
  static const String managerDashboardTrendCompletion = 'Completion rate';
  static const String managerDashboardActiveCycle = 'Active cycle';
  static const String managerDashboardNoReportsTitle =
      'You don\'t manage any team members';
  static const String managerDashboardNoReportsMessage =
      'You\'re set up as a manager but no direct reports are assigned to you yet. Open My KRA to rate yourself, or contact HR.';
  static const String managerDashboardNoReportsCta = 'Go to My KRA';

  // ───── Team list ─────
  static const String managerTeamTitle = 'My team';
  static const String managerTeamSearchHint = 'Search by name or code';
  static const String managerTeamFilterAll = 'All';
  static const String managerTeamFilterPending = 'Pending My Review';
  static const String managerTeamFilterCompleted = 'Completed';
  static const String managerTeamFilterNotSubmitted = 'Not Submitted';
  static const String managerTeamFilterOverdue = 'Overdue';
  static const String managerTeamEmptyAll =
      'Your team list is empty. Reach out to HR if this is unexpected.';
  static const String managerTeamEmptyPending =
      'No one is waiting for your review right now. 🎉';
  static const String managerTeamEmptyCompleted =
      'You haven\'t completed any reviews this cycle yet.';
  static const String managerTeamEmptyNotSubmitted =
      'All your team members have started their reviews.';
  static const String managerTeamEmptyOverdue =
      'No overdue reviews — great job staying on top of things!';
  static const String managerTeamStateNotStarted = 'Not Started';
  static const String managerTeamStateInProgress = 'In Progress';
  static const String managerTeamStateReadyForReview = 'Ready for Review';
  static const String managerTeamStateYouRated = 'You Rated';
  static const String managerTeamStateFinalized = 'Finalized';
  static const String managerTeamStateOverdue = 'Overdue';
  static const String managerTeamBulkSelectMode = 'Select to approve';
  static const String managerTeamBulkApproveCta = 'Approve';
  static const String managerTeamBulkOnlyPending =
      'Only "Ready for Review" reviews can be approved here.';
  static const String managerTeamBulkSelectedCount = 'selected';

  // ───── Team member profile ─────
  static const String managerProfileTabProfile = 'Profile';
  static const String managerProfileTabCurrent = 'Current Review';
  static const String managerProfileTabHistory = 'History';
  static const String managerProfileFySummary = 'This year';
  static const String managerProfileFyTotalReviews = 'Total reviews';
  static const String managerProfileFyFinalized = 'Finalized';
  static const String managerProfileFyPending = 'Pending';
  static const String managerProfileFyAverage = 'Avg. final score';
  static const String managerProfileNoCurrentReview =
      'No review assigned for the active cycle.';

  // ───── Review detail ─────
  static const String managerReviewDetailTitle = 'Review detail';
  static const String managerReviewDetailStartRating = 'Start rating';
  static const String managerReviewDetailEditRating = 'Edit my rating';
  static const String managerReviewDetailWaitingTitle =
      'Waiting for self-rating';
  static const String managerReviewDetailWaitingMessage =
      'hasn\'t finished their self-rating yet. You\'ll be able to rate once they submit.';
  static const String managerReviewDetailNotStartedTitle =
      'Hasn\'t started yet';
  static const String managerReviewDetailNotStartedMessage =
      'hasn\'t opened their self-rating for this cycle.';
  static const String managerReviewDetailFinalizedTitle = 'Finalized';
  static const String managerReviewDetailIncentive = 'Incentive earned';
  static const String managerReviewDetailManagerComment =
      'Your overall comment';
  static const String managerReviewDetailPreviousReviews = 'Previous reviews';
  static const String managerReviewDetailWaitingForEmployee =
      'Employee hasn\'t submitted their self-rating yet. You\'ll be able to rate once they finish.';
  static const String managerReviewDetailWindowClosed =
      'The manager-review window is closed. Contact HR if you need to re-open this review.';
  static const String managerReviewDetailFinalisedReadOnly =
      'This review has been finalised. Scores are read-only.';

  // ───── Manager-rate matrix ─────
  static const String managerRateTitle = 'Rate';
  static const String managerRateTotalLabel = 'Weighted total';
  static const String managerRateSelfChipPrefix = 'Self:';
  static const String managerRateRemarkHint =
      'Optional comment for this cell (200 char max)';
  static const String managerRateCommentLabel = 'Your overall comment';
  static const String managerRateCommentHint =
      'Leave an overall comment for the employee…';
  static const String managerRateReadOnlyLocked = 'Locked';

  /// Shown on a cell whose month has not finished yet. Distinct from
  /// "Locked", which means HR closed the month early — this one resolves by
  /// itself when the month ends, and saying "Locked" would send the manager
  /// to HR for nothing.
  static const String managerRateReadOnlyMonthOpen = 'In progress';

  /// A month that HAS finished but whose rating window has since passed.
  /// Distinct from `managerRateReadOnlyMonthOpen` ("In progress"), which is
  /// the opposite direction in time — saying "In progress" about July in
  /// October would be plainly false.
  static const String managerRateReadOnlyWindowClosed = 'Window closed';

  /// Why the submit button is withheld mid-quarter. Names the date so it reads
  /// as a schedule rather than a fault — the manager has done nothing wrong,
  /// and their ratings are already saved.
  static String managerRateSubmitOpensOn(String date, String lastMonth) =>
      'Submit opens $date, once $lastMonth closes. Your ratings are saved '
      'as you go.';
  static const String managerRateReadOnlyAuto = 'Auto';

  /// The manager's rating may not exceed the employee's own (the server
  /// refuses it too). Shown inline under the My Team score cell.
  static String managerRateAboveSelf(String self) =>
      "Can't be above the employee's self rating ($self)";
  static const String managerRateSelfNa =
      'The employee marked this N/A; leave it blank';
  static const String managerRateOutOfRange =
      'Score must be between 0 and the item\'s maximum.';
  static const String managerRateIncompleteScores =
      'Rate every applicable cell before submitting.';
  static const String managerRateAutoSavedLabel = 'Saved';
  static const String managerRateAutoSavingLabel = 'Saving…';
  static const String managerRateAutoSaveFailed = 'Couldn\'t save — retrying';
  static const String managerRateRetry = 'Retry';
  static const String managerRateReviewCta = 'Review';
  static const String managerRateReviewTitle = 'Review your ratings';
  static const String managerRateSubmitCta = 'Submit final';
  static const String managerRateBackToEdit = 'Back to edit';
  static const String managerRateUnsavedTitle = 'Save in progress';
  static const String managerRateUnsavedMessage =
      'Auto-save is still in flight. Leave anyway? Your most recent edits may not be saved.';
  static const String managerRateConfirmTitle = 'Submit this review?';
  static const String managerRateConfirmMessage =
      'Once submitted, you cannot change scores unless you reopen within the deadline.';
  static const String managerRateOfflineTooltip = 'Internet required to submit';
  static const String managerRateSuccessTitle = 'Review submitted ✓';
  static const String managerRateSuccessSubtitle = 'Your rating is locked in.';
  static const String managerRateSuccessViewSubmission = 'View submission';
  static const String managerRateSuccessBackToTeam = 'Back to team';
  static const String managerRatePartialTitle = 'Saved — review not finalised';
  static const String managerRatePartialSubtitle =
      'Your scores are saved. The review can\'t move forward yet:';
  static const String managerRatePartialTryAgain = 'Try submit again';
  static const String managerRatePartialBackToReview = 'Back to review';

  // ───── Submit response code → user message mapping ─────
  static const String managerRateErrorIncompleteAfterCopy =
      'Ops or Finance hasn\'t filled in some scores yet.';
  static const String managerRateErrorMonthLocked =
      'One of the months in this review is locked.';

  // ───── Bulk approve ─────
  static const String bulkApproveTitle = 'Approve reviews';
  static const String bulkApproveCount = 'Approve {count} reviews?';
  static const String bulkApproveOptionalComment =
      'Optional comment (applies to all)';
  static const String bulkApproveCommentHint =
      'Add a short note to every approved review…';
  static const String bulkApproveWarning =
      'This copies the employee\'s self-ratings as your ratings for items you score. Items scored by Ops/Finance are not affected.';
  static const String bulkApproveConfirmCta = 'Confirm & Approve';
  static const String bulkApproveResultTitle = 'Approval result';
  static const String bulkApproveResultApproved = 'Approved';
  static const String bulkApproveResultSkipped = 'Skipped';
  static const String bulkApproveResultAllSuccess = 'All reviews approved.';
  static const String bulkApproveResultSomeSkipped =
      '{approved} approved, {skipped} skipped';
  static const String bulkApproveDone = 'Done';
  static const String bulkSkipReasonIncomplete =
      'Ops or Finance hasn\'t filled in their scores yet — you\'ll need to wait or rate manually.';
  static const String bulkSkipReasonNotSubmitted =
      'Employee hasn\'t finished their self-rating.';
  static const String bulkSkipReasonDeadlinePassed =
      'Review deadline has passed.';
  static const String bulkSkipReasonOther =
      'This review couldn\'t be approved.';

  // ───── Bulk approve confirm / result ─────
  static const String managerBulkApproveTitle = 'Bulk approve';
  static const String managerBulkApproveSelected = 'SELECTED REVIEWS';
  static const String managerBulkApproveCommentLabel =
      'Overall comment (applied to all)';
  static const String managerBulkApproveCommentHint =
      'Optional — leave blank to skip';
  static const String managerBulkApproveCta = 'Approve all';
  static const String managerBulkApproveConfirmTitle = 'Approve these reviews?';
  static const String managerBulkApproveConfirmMessage =
      'Reviews that can be finalised will transition to MANAGER_RATED_ALL. Others will be skipped with a reason — you can rate them individually afterwards.';
  static const String managerBulkApproveResultCleanTitle =
      'All reviews approved ✓';
  static const String managerBulkApproveResultMixedTitle = 'Partial approve';
  static const String managerBulkApproveResultAllSkippedTitle =
      'No reviews approved';
  static const String managerBulkApproveApprovedCount = 'APPROVED';
  static const String managerBulkApproveSkippedCount = 'SKIPPED';
  static const String managerBulkApproveBackToTeam = 'Back to team';
  static const String managerBulkApproveRateIndividually =
      'Rate skipped individually';

  // ───── Manager profile (mode switcher) ─────
  static const String managerProfileTitle = 'Profile';
  static const String managerProfileModeSectionLabel = 'VIEW MODE';
  static const String managerProfileModeMyTeam = 'My Team';
  static const String managerProfileModeMyReview = 'My Review';

  // ───── Team history ─────
  static const String managerHistoryTitle = 'Team history';
  static const String managerHistoryEmptyTitle = 'Pick a team member';
  static const String managerHistoryEmptyMessage =
      'Open a team member from the Team tab to see their quarterly '
      'review history.';
  static const String managerHistoryOpenTeam = 'Open Team';

  // ───── Drawer / shared ─────
  static const String hrDrawerSwitchToManager = 'Switch to Manager view';

  // ─────────────────────────────────────────────────────────────────
  // My KRA (universal self-view) + cross-role workspace switching
  // ─────────────────────────────────────────────────────────────────

  // Empty state on the home tab when the signed-in user has no active
  // KRA/review yet (no active cycle). Shown to EVERY role — a manager or
  // HR admin who hasn't been assigned a KRA lands here too.
  static const String myKraEmptyTitle = 'No active KRA yet';
  static const String myKraEmptyMessage =
      'You don\'t have a KRA to fill right now. It\'ll show up here as soon '
      'as one is assigned to you.';

  // Workspace switcher — lets manager/HR roles hop from their own KRA
  // (the default landing) into the extra areas their role unlocks.
  static const String workspaceSwitchTitle = 'Switch workspace';
  static const String workspaceSwitchTooltip = 'Switch workspace';
  static const String workspaceMyKra = 'My KRA';
  static const String workspaceMyKraSubtitle = 'Your own review & self-rating';
  static const String workspaceMyTeam = 'My Team';
  static const String workspaceMyTeamSubtitle = 'Review your team';
  static const String workspaceReviews = 'Reviews';
  static const String workspaceReviewsSubtitle =
      'Rate & approve monthly KRA reviews';
  static const String workspaceHrAdmin = 'HR Admin';
  static const String workspaceHrAdminSubtitle =
      'Employees, templates & reports';
}
