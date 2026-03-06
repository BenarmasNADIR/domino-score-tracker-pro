// Basic widget test for Domino Score Tracker.

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('App renders correctly', (WidgetTester tester) async {
    // Build the Domino Score Tracker app and trigger a frame.
    await tester.pumpWidget(const DominoScoreApp());

    // Verify that the app title is displayed.
    expect(find.text('Domino Tracker'), findsOneWidget);

    // Verify that both team scores start at 0.
    expect(find.text('0'), findsNWidgets(2));

    // Verify that Team A and Team B labels are displayed.
    expect(find.text('Team A'), findsOneWidget);
    expect(find.text('Team B'), findsOneWidget);
  });
}
