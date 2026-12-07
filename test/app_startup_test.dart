import 'dart:async';

import 'package:fitmeadi/main.dart';
import 'package:fitmeadi/screens/main_nav_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the startup screen while saved state is restoring', (
    tester,
  ) async {
    final initialization = Completer<void>();

    await tester.pumpWidget(MyApp(initialization: initialization.future));

    expect(find.text('Restoring your workout...'), findsOneWidget);
    expect(find.byType(MainNavScreen), findsNothing);

    initialization.complete();
    await tester.pump();

    expect(find.byType(MainNavScreen), findsOneWidget);
  });
}
