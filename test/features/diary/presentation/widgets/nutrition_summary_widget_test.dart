import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:train_libre/features/diary/domain/models/daily_nutrition.dart';
import 'package:train_libre/features/diary/presentation/widgets/nutrition_summary_widget.dart';
import 'package:train_libre/generated/app_localizations.dart';
import 'package:train_libre/services/unit_service.dart';

void main() {
  testWidgets(
    'diary keeps the actual totals, units and action on a small screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({'unit_system': 'metric'});
      final units = UnitService();
      addTearDown(units.dispose);
      var added = 0;
      var options = 0;
      final data = DailyNutrition(
        calories: 2345,
        targetCalories: 2100,
        protein: 92,
        targetProtein: 120,
        water: 1500,
        targetWater: 2400,
        salt: 3,
        targetSalt: 6,
      );

      Future<void> render({
        required double scale,
        required String extra,
      }) async {
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: units,
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SizedBox(
                    width: 288,
                    child: Builder(
                      builder: (context) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(scale),
                          disableAnimations: true,
                        ),
                        child: NutritionSummaryWidget(
                          nutritionData: data,
                          l10n: AppLocalizations.of(context)!,
                          extraNutrient: extra,
                          dayOptions: IconButton(
                            onPressed: () => options++,
                            icon: const Icon(Icons.more_horiz),
                          ),
                          onAddFood: () => added++,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await render(scale: 1, extra: 'salt');
      expect(find.text('2345 / 2100 kcal'), findsOneWidget);
      expect(find.text('92 / 120 g'), findsOneWidget);
      expect(find.text('1500 / 2400 ml'), findsOneWidget);
      expect(find.text('3 / 6 g'), findsOneWidget);
      expect(find.text('Fiber'), findsNothing);
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.tap(find.text('Add food'));
      expect(options, 1);
      expect(added, 1);

      data.targetCalories = 0;
      await units.setUnitSystem(UnitSystem.imperial);
      await render(scale: 1.8, extra: 'unknown');
      expect(find.text('2345 kcal'), findsOneWidget);
      expect(find.text('51 / 81 fl oz'), findsOneWidget);
      expect(find.text('Salt'), findsNothing);
      expect(find.text('Fiber'), findsOneWidget);
    },
  );
}
