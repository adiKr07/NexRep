import 'package:fitmeadi/providers/body_weight_tracker.dart';
import 'package:fitmeadi/screens/analytics_tab.dart';
import 'package:fitmeadi/screens/body_weight_screen.dart';
import 'package:fitmeadi/screens/home_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'database_test_utils.dart';

void main() {
  setUp(() async {
    await resetTestDatabase();
    await bodyWeightTracker.restore();
  });

  testWidgets('analytics can record a weigh-in and open its graph', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AnalyticsScreen()));

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Body weight trend'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Log body weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '72.4');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(BodyWeightScreen), findsOneWidget);
    expect(find.text('72.4 kg'), findsOneWidget);
  });

  testWidgets('home does not show body-weight tracking', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeTab()));

    expect(find.text('Body weight'), findsNothing);
    expect(find.text('Log weight'), findsNothing);
  });

  test('body-weight entries persist in date order', () async {
    final olderDate = DateTime(2026, 12, 1);
    final newerDate = DateTime(2026, 12, 5);
    await bodyWeightTracker.addEntry(weightKg: 74, recordedAt: newerDate);
    await bodyWeightTracker.addEntry(weightKg: 75, recordedAt: olderDate);

    final restoredTracker = BodyWeightTracker();
    await restoredTracker.restore();

    expect(restoredTracker.entries.map((entry) => entry.weightKg), [75, 74]);
    expect(restoredTracker.latestEntry?.weightKg, 74);
  });
}
