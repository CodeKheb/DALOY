import 'package:flutter_test/flutter_test.dart';
import 'package:daloy/app/app.dart';

void main() {
  testWidgets('DALOY app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DaloyApp());
    await tester.pumpAndSettle();

    // Verify that the DALOY brand name is displayed in the App Bar.
    expect(find.text('DALOY'), findsWidgets);
  });
}
