import 'package:competitiondemo/intent.dart';
import 'package:competitiondemo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const sample = 'నాకు రేపు పొలంలో పని చేయడానికి ఐదుగురు కూలీలు కావాలి.';

void main() {
  test('extracts Telugu agricultural intent and rolls dates over', () {
    final result = extractIntent(sample, DateTime(2026, 11, 30));
    expect(result.category, 'Agricultural Workers');
    expect(result.workers, 5);
    expect(result.date, DateTime(2026, 12, 1));
    expect(extractIntent('వ్యవసాయానికి ౭ మంది', DateTime(2026)).workers, 7);
    expect(extractIntent('test', DateTime(2026)).workers, isNull);
  });

  test(
    'recognizes common Telugu services and leaves ambiguous requests open',
    () {
      expect(detectServiceCategory('నాకు పెయింటర్లు కావాలి'), 'Painting');
      expect(detectServiceCategory('పైపు లీక్ అవుతోంది'), 'Plumbing');
      expect(detectServiceCategory('ఎలక్ట్రీషియన్ కావాలి'), 'Electrical');
      expect(detectServiceCategory('వడ్రంగి కావాలి'), 'Carpentry');
      expect(detectServiceCategory('ప్లంబర్ మరియు పెయింటర్ కావాలి'), isNull);
      expect(detectServiceCategory('నాకు ప్రత్యేక సహాయం కావాలి'), isNull);
    },
  );

  for (final (requirement, category) in const [
    (sample, 'Agricultural Workers'),
    ('నాకు రేపు ఐదుగురు ప్రత్యేక సహాయకులు కావాలి.', 'Other'),
  ]) {
    testWidgets('confirmed need persists under $category', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final store = DemandStore(SharedPreferencesAsync());
      await tester.pumpWidget(DemoApp(store: store));
      await tester.tap(find.text('Save My Need'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, requirement);
      await tester.tap(find.text('Extract details from text'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Confirm and save'),
        180,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();
      expect(find.text('Demand Services'), findsOneWidget);
      expect(find.text('Workers: 5'), findsOneWidget);
      final reloaded = await DemandStore(SharedPreferencesAsync()).load();
      expect(find.text(category), findsOneWidget);
      expect(reloaded.single['category'], category);
      expect(reloaded.single['requirement'], requirement);
      expect(reloaded.single['originalSpeech'], isNull);
    });
  }
}
