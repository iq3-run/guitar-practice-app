import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/app.dart';

void main() {
  testWidgets('starts', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GuitarPracticeApp()));
    expect(find.text('準備中'), findsOneWidget);
  });
}
