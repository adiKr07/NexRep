import 'package:fitmeadi/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('single-select sheet returns the selected option', (
    tester,
  ) async {
    Future<String?>? selection;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  selection = AppBottomSheet.singleSelect<String>(
                    context,
                    title: 'Choose graph',
                    selectedValue: 'volume',
                    options: const [
                      AppSheetOption<String>(
                        icon: Icons.show_chart,
                        label: 'Volume',
                        value: 'volume',
                      ),
                      AppSheetOption<String>(
                        icon: Icons.fitness_center,
                        label: 'Strength',
                        value: 'strength',
                      ),
                    ],
                  );
                },
                child: const Text('Open picker'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    expect(find.text('Choose graph'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('Strength'));
    await tester.pumpAndSettle();

    expect(await selection, 'strength');
    expect(find.text('Choose graph'), findsNothing);
  });

  testWidgets('action callback runs after the sheet has closed', (
    tester,
  ) async {
    Future<void>? openedSheet;
    var actionRan = false;
    var actionRanAfterDismissal = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  openedSheet = AppBottomSheet.show<void>(
                    context,
                    options: [
                      AppSheetOption<void>(
                        icon: Icons.delete_outline,
                        label: 'Delete',
                        isDestructive: true,
                        onTap: () {
                          actionRan = true;
                          actionRanAfterDismissal = !Navigator.of(
                            context,
                          ).canPop();
                        },
                      ),
                    ],
                  );
                },
                child: const Text('Open actions'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    await tester.pumpAndSettle();
    await openedSheet;

    expect(actionRan, isTrue);
    expect(actionRanAfterDismissal, isTrue);
  });

  testWidgets('confirm sheet returns false when cancelled', (tester) async {
    Future<bool?>? confirmation;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  confirmation = AppBottomSheet.confirm(
                    context,
                    title: 'Delete set?',
                    message: 'This action cannot be undone.',
                    confirmLabel: 'Delete',
                    isDestructive: true,
                  );
                },
                child: const Text('Open confirmation'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open confirmation'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Delete')).style?.color,
      Colors.redAccent,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await confirmation, isFalse);
  });
}
