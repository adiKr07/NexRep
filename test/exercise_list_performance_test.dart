import 'package:fitmeadi/screens/exercise_library_analytics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exercise library builds images only after expanding', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ExerciseLibraryAnalyticsScreen()),
    );

    expect(find.byType(Image), findsNothing);

    await tester.tap(find.text('Back').first);
    await tester.pump();

    expect(find.byType(Image), findsNWidgets(6));
  });

  testWidgets('exercise library searches and opens matching exercises', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ExerciseLibraryAnalyticsScreen()),
    );

    await tester.tap(find.byTooltip('Search exercises'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lat pulldown');
    await tester.pumpAndSettle();

    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Lat Pulldown'), findsOneWidget);
    expect(find.text('Chest'), findsNothing);

    await tester.tap(find.text('Lat Pulldown'));
    await tester.pumpAndSettle();
    expect(find.text('Lat Pulldown'), findsOneWidget);
  });
}
