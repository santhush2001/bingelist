// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:bingelist/app/bingelist_app.dart';

void main() {
  testWidgets('Wednesday opens from Discover to its details screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BingeListApp());

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Wednesday'));
    await tester.tap(find.text('Wednesday'));
    await tester.pumpAndSettle();

    expect(find.text('WEDNESDAY'), findsOneWidget);
    expect(find.text('TMDB Rating'), findsOneWidget);
  });
}
