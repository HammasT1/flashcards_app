import 'package:flashcard_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // The card shimmer animation repeats forever, so pumpAndSettle never
  // finishes; pump enough frames for sheets, dialogs and routes instead.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FlashcardApp());
    await settle(tester);
  }

  testWidgets('add, edit and delete a card from the manage screen', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Manage Cards'));
    await settle(tester);
    expect(find.text('Manage cards (3)'), findsOneWidget);

    // Add
    await tester.tap(find.text('Add card'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Question'),
      'What is a StatefulWidget?',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Answer'),
      'A widget with mutable state.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add card'));
    await settle(tester);
    expect(find.text('Manage cards (4)'), findsOneWidget);
    expect(find.text('What is a StatefulWidget?'), findsOneWidget);

    // Edit
    await tester.tap(find.text('What is a StatefulWidget?'));
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'What is a StatefulWidget?'),
      'Define StatefulWidget',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('Define StatefulWidget'), findsOneWidget);

    // Delete by swiping, then undo
    await tester.drag(
      find.text('Define StatefulWidget'),
      const Offset(-800, 0),
    );
    await settle(tester);
    expect(find.text('Manage cards (3)'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Manage cards (4)'), findsOneWidget);
  });

  testWidgets('empty fields are rejected', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Add card'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add card'));
    await settle(tester);
    expect(find.text('Question is required'), findsOneWidget);
    expect(find.text('Answer is required'), findsOneWidget);
  });

  testWidgets('delete current card from home screen', (tester) async {
    await pumpApp(tester);
    expect(find.text('Card 1 of 3'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);
    expect(find.text('Card 1 of 2'), findsOneWidget);
  });
}
