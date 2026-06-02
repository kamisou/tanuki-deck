import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/app.dart';

void main() {
  testWidgets('app boots to the dashboard', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: JapaneseLearningApp()),
    );
    // Let the stubbed catalogue future resolve.
    await tester.pumpAndSettle();

    expect(find.text('日本語'), findsOneWidget);
    expect(find.text('Lessons'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
  });
}
