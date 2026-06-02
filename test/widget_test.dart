import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:japanese_learning_app/app.dart';

void main() {
  setUpAll(() {
    // Keep tests offline & deterministic: don't fetch web fonts at runtime.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('app boots to the dashboard', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: JapaneseLearningApp()),
    );
    // Let the stubbed catalogue future resolve.
    await tester.pumpAndSettle();

    expect(find.text('Nihongo'), findsOneWidget);
    expect(find.text('Lessons'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
  });
}
