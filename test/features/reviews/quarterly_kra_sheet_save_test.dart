import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vistar_app/core/api/api_error.dart';
import 'package:vistar_app/core/constants/app_strings.dart';
import 'package:vistar_app/core/enums/kra_reviewer.dart';
import 'package:vistar_app/features/auth/data/models/user.dart';
import 'package:vistar_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review.dart';
import 'package:vistar_app/features/reviews/data/models/monthly_review_summary.dart';
import 'package:vistar_app/features/reviews/data/models/review_stage.dart';
import 'package:vistar_app/features/reviews/data/models/row_score.dart';
import 'package:vistar_app/features/reviews/data/repositories/mock_monthly_review_repository.dart';
import 'package:vistar_app/features/reviews/presentation/providers/kra_reviewer_map_provider.dart';
import 'package:vistar_app/features/reviews/presentation/providers/monthly_review_providers.dart';
import 'package:vistar_app/features/reviews/presentation/screens/quarterly_kra_sheet_screen.dart';

import '../../audit/_sheet_harness.dart';

/// Saving a score on the quarterly sheet: the answer updates the sheet, no
/// second download of the quarter, and nothing typed meanwhile gets lost.
///
/// A server with a memory. Each save is answered with the review as it was
/// when the request came in, and only after [answer] when [slow].
class _Server extends MockMonthlyReviewRepository {
  _Server(MonthlyReview july) : super(now: DateTime(2026, 10, 2)) {
    stored = july;
  }
  late MonthlyReview stored;
  int loads = 0;
  bool slow = false;

  /// What reached the server, in order: "k1 6.0", with "+file" or "-file" when
  /// the attachment is replaced or removed, and "submit".
  final List<String> got = [];
  final List<Completer<ApiError?>> _waiting = [];
  int get waiting => _waiting.length;
  Future<void> answer(WidgetTester t, {ApiError? error}) async {
    _waiting.removeAt(0).complete(error);
    await settle(t);
  }

  @override
  Future<List<MonthlyReview?>> getMonths(
      String employeeId, List<ReviewPeriod> months,
      {bool mine = false, UserRole? scopeRole}) async {
    loads++;
    return [stored.copyWith(projectLocation: 'Chakan'), null, null];
  }

  @override
  Future<MonthlyReview> saveStageScores(String reviewId, ReviewStage stage,
      {required Map<String, RowScore> rowScores}) async {
    for (final MapEntry(key: id, value: s) in rowScores.entries) {
      got.add('$id ${s.value}'
          '${s.remark == null ? '' : ' ${s.remark}'}'
          '${s.proofFile != null ? ' +file' : s.clearProofFile ? ' -file' : ''}');
    }
    final before = stored;
    stored = stored.copyWith(rows: [
      for (final row in stored.rows)
        rowScores.containsKey(row.id)
            ? row.withStageScore(
                stage, _keepFile(rowScores[row.id]!, row.scoreFor(stage)))
            : row,
    ]);
    final answer = stored;
    if (slow) {
      final reply = Completer<ApiError?>();
      _waiting.add(reply);
      final error = await reply.future;
      if (error != null) {
        stored = before;
        throw error;
      }
    }
    return answer;
  }

  static RowScore _keepFile(RowScore sent, RowScore? had) => RowScore(
        value: sent.value,
        remark: sent.remark,
        proofFileName: sent.clearProofFile
            ? null
            : sent.proofFile?.name ?? had?.proofFileName,
      );

  @override
  Future<MonthlyReview> submitStage(String reviewId, ReviewStage stage,
      {Map<String, RowScore>? rowScores,
      bool? approved,
      String? comment,
      required String actorId,
      required String actorName}) async {
    got.add('submit');
    return stored;
  }
}

const _refused = ApiError(
  type: ApiErrorType.validation,
  code: 'VAL_SCORE_RANGE',
  message: 'That score was refused.',
  statusCode: 400,
);

void main() {
  /// The sheet of July with KRAs k1, k2 and k3, self-rated 100% each, as their
  /// manager sees it. [file]: k1 is rated 50% already, with an attachment.
  Future<_Server> open(WidgetTester t, {bool file = false}) async {
    t.view.physicalSize = const Size(1400, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final server = _Server(monthReview(july, rows: [
      for (final (i, id) in ['k1', 'k2', 'k3'].indexed)
        kra(id: id, name: 'KRA $id', self: 10, order: i, weight: 30),
    ]));
    if (file) {
      server.stored = server.stored.copyWith(rows: [
        for (final row in server.stored.rows)
          row.id != 'k1'
              ? row
              : row.withStageScore(ReviewStage.reportingManagerRating,
                  const RowScore(value: 5, proofFileName: 'photo.jpg')),
      ]);
    }
    await t.pumpWidget(ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => AuthNotifier(SignedOut())),
        currentReviewScopeProvider.overrideWithValue(const ReviewScope(
            userId: 'mgr1', userName: 'Manish', role: UserRole.manager)),
        monthlyReviewRepositoryProvider.overrideWithValue(server),
        selectedPeriodProvider.overrideWith((ref) => july),
        monthlyReviewListProvider
            .overrideWith((ref, period) async => <MonthlyReviewSummary>[]),
        kraReviewerMapProvider.overrideWith((ref, employeeId) async => (
              byName: const <String, KraReviewer>{},
              byOrder: const <KraReviewer?>[],
            )),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(initialLocation: '/home/sheet', routes: [
          GoRoute(
            path: '/home',
            builder: (_, __) => const Scaffold(body: Text('Home')),
            routes: [
              GoRoute(
                path: 'sheet',
                builder: (_, __) => QuarterlyKraSheetScreen(
                    employeeId: 'emp1', clock: auditNow),
              ),
            ],
          ),
        ]),
      ),
    ));
    await settle(t);
    expect(server.loads, 1);
    return server;
  }

  /// Rates the first KRA not rated yet.
  Future<void> rate(WidgetTester t, String percent) async {
    await tapVisible(t, find.text('Rate').first);
    await tapVisible(t, find.text(percent).last);
    await tapVisible(t, find.textContaining('Save ').last);
  }

  final unrated = find.text('Rate');

  testWidgets('the answer is shown; the quarter is not downloaded again',
      (t) async {
    final server = await open(t);
    expect(unrated, findsNWidgets(3));
    await rate(t, '50%');
    expect(server.got, ['k1 5.0']);
    expect(server.loads, 1);
    expect(unrated, findsNWidgets(2));
    expect(find.textContaining('50%'), findsWidgets);
    expect(find.textContaining('Chakan'), findsWidgets,
        reason: 'the answer has no location; the loaded one stays');
    await drainSnackBars(t);
  });

  testWidgets(
      'scores typed while a save is on its way stay, and are sent in order',
      (t) async {
    final server = await open(t);
    server.slow = true;
    await rate(t, '50%');
    expect(unrated, findsNWidgets(2), reason: 'shown before the answer');
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    await rate(t, '75%');
    await rate(t, '90%');
    expect(unrated, findsNothing);
    expect(server.got, ['k1 5.0'], reason: 'one at a time');

    // This answer knows nothing of k2 and k3.
    await server.answer(t);
    expect(unrated, findsNothing);
    expect(server.got, ['k1 5.0', 'k2 7.5']);
    await server.answer(t);
    expect(unrated, findsNothing);
    await server.answer(t);
    expect(unrated, findsNothing);
    expect(server.got, ['k1 5.0', 'k2 7.5', 'k3 9.0']);
    expect(server.loads, 1);
    expect(server.waiting, 0);
    await drainSnackBars(t);
  });

  testWidgets('a refused score goes back to what is stored; the others stay',
      (t) async {
    final server = await open(t);
    server.slow = true;
    await rate(t, '50%');
    await rate(t, '75%');
    await server.answer(t, error: _refused);
    expect(find.text('That score was refused.'), findsOneWidget);
    expect(unrated, findsNWidgets(2), reason: 'k1 and k3');
    await server.answer(t);
    expect(server.got, ['k1 5.0', 'k2 7.5']);
    expect(unrated, findsNWidgets(2));
    await drainSnackBars(t);
  });

  testWidgets('left before the answer: still sent, and a refusal still said',
      (t) async {
    final server = await open(t);
    server.slow = true;
    await rate(t, '50%');
    await rate(t, '75%');
    GoRouter.of(t.element(find.byType(QuarterlyKraSheetScreen))).go('/home');
    await settle(t);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Home'), findsOneWidget);
    await server.answer(t);
    expect(server.got, ['k1 5.0', 'k2 7.5']);
    await server.answer(t, error: _refused);
    expect(find.text('That score was refused.'), findsOneWidget);
    await drainSnackBars(t);
  });

  testWidgets('a reason and a score of one KRA, one on the heels of the other',
      (t) async {
    final server = await open(t, file: true);
    server.slow = true;
    // Change the score of k1; its attachment stays on the screen.
    await tapVisible(t, find.text('50%').first);
    await tapVisible(t, find.text('75%').last);
    await tapVisible(t, find.textContaining('Save ').last);
    // Then write the reason, before that is answered.
    await tapVisible(t, find.text('Reason & proof').first);
    expect(find.text('photo.jpg'), findsWidgets);
    await tapVisible(t, find.text('photo.jpg').first);
    await t.enterText(find.byType(TextField), 'Two audits');
    await tapVisible(t, find.text('Save').last);
    await server.answer(t);
    await server.answer(t);
    expect(server.got, ['k1 7.5', 'k1 7.5 Two audits'],
        reason: 'the new score, and the attachment not removed');
    expect(find.text('Two audits'), findsWidgets);
    expect(server.loads, 1);
    await drainSnackBars(t);
  });

  testWidgets('submitting waits for the scores on their way', (t) async {
    final server = await open(t, file: true);
    server.slow = true;
    await rate(t, '75%');
    await tapVisible(t, find.text(AppStrings.mgrSubmitAction));
    expect(find.text(AppStrings.mgrSubmitConfirmTitle), findsNothing);
    await server.answer(t);
    expect(find.text(AppStrings.mgrSubmitConfirmTitle), findsOneWidget);
    await tapVisible(t, find.text(AppStrings.mgrSubmitConfirmAction));
    expect(server.got, ['k2 7.5', 'submit']);
    expect(server.loads, 2, reason: 'a submit does read the quarter again');
    await t.tap(find.text(AppStrings.commonClose));
    await drainSnackBars(t);
  });

  testWidgets('and does not go on when one of them was refused', (t) async {
    final server = await open(t);
    server.slow = true;
    await rate(t, '75%');
    await tapVisible(t, find.text(AppStrings.mgrSubmitAction));
    await server.answer(t, error: _refused);
    expect(find.text(AppStrings.mgrSubmitConfirmTitle), findsNothing);
    expect(find.text(AppStrings.mgrSubmitAction), findsNothing,
        reason: 'nothing is rated after all');
    expect(server.got, ['k1 7.5']);
    await drainSnackBars(t);
  });
}
