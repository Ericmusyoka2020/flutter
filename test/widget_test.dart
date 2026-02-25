import 'package:flutter_test/flutter_test.dart';
import 'package:m_ledger/main.dart';

void main() {
  testWidgets('App starts correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MLedgerApp());

    // Verify that splash screen shows
    expect(find.text('M-Ledger'), findsOneWidget);
  });
}
