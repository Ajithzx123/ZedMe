import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:project2027/app/app.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('shell shows five tabs and switches between them', (
    tester,
  ) async {
    await tester.pumpWidget(const AscendApp());
    await tester.pumpAndSettle();

    for (final label in ['Today', 'Progress', 'Coach', 'Journal', 'Profile']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.textContaining('arrive in Phase 1'), findsOneWidget);

    await tester.tap(find.text('Coach'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Phase 5'), findsOneWidget);
  });
}
