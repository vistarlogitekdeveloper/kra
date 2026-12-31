import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vistar_app/core/api/api_error.dart';
import 'package:vistar_app/features/employee/presentation/providers/my_kra_providers.dart';
import 'package:vistar_app/features/employee/presentation/screens/home/widgets/my_kras_summary_card.dart';
import 'package:vistar_app/features/hr/presentation/providers/hr_dashboard_providers.dart';
import 'package:vistar_app/features/hr/presentation/widgets/location_heatmap.dart';

/// A card that could not load says why in words, not `ApiError(type, code=…)`.
void main() {
  const offline = ApiError(
    type: ApiErrorType.network,
    message: 'No internet connection. Please check your network.',
    code: 'NO_CONNECTION',
  );

  final cards = <String, Widget>{
    'My KRAs': const MyKrasSummaryCard(cycleId: 'c1'),
    'Location heatmap': const LocationHeatmap(cycleId: 'c1'),
  };

  for (final MapEntry(key: name, value: card) in cards.entries) {
    testWidgets('$name shows the message, not the error object',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          myActiveAssignmentProvider('c1')
              .overrideWith((ref) async => throw offline),
          hrLocationHeatmapProvider('c1')
              .overrideWith((ref) async => throw offline),
        ],
        child: MaterialApp(home: Scaffold(body: card)),
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(offline.message), findsOneWidget);
      expect(find.textContaining('ApiError('), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
