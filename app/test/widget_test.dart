import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/app.dart';

void main() {
  testWidgets('first launch is in Bangla', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: RentStackApp()));
    await tester.pumpAndSettle();
    expect(find.text('RentStack'), findsOneWidget);
    expect(find.text('এগিয়ে যান'), findsOneWidget);
  });
}
