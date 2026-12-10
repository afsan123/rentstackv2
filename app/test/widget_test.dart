import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/main.dart';

void main() {
  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const RentStackApp());
    expect(find.text('RentStack'), findsOneWidget);
  });
}
