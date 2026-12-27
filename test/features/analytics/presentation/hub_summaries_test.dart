import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:train_libre/data/database_helper.dart';
import 'package:train_libre/data/drift_database.dart' as db;
import 'package:train_libre/features/analytics/presentation/widgets/statistics_overview_card.dart';
import 'package:train_libre/features/diary/presentation/nutrition_hub_screen.dart';
import 'package:train_libre/features/profile/data/profile_repository.dart';
import 'package:train_libre/features/profile/domain/models/goal_model.dart';
import 'package:train_libre/features/profile/domain/models/goal_progress.dart';
import 'package:train_libre/features/profile/domain/repositories/profile_repository.dart';
import 'package:train_libre/features/profile/presentation/widgets/active_goal_dashboard_widget.dart';
import 'package:train_libre/features/workout/data/sources/workout_local_data_source.dart';
import 'package:train_libre/generated/app_localizations.dart';
import 'package:train_libre/l10n/app_localization_delegates.dart';
import 'package:train_libre/services/unit_service.dart';

void main() {
  final helper = DatabaseHelper.instance;
  late db.AppDatabase database;
  setUp(() {
    SharedPreferences.setMockInitialValues({'unit_system': 'metric'});
    database = db.AppDatabase(NativeDatabase.memory());
    DatabaseHelper.setDriftDb(database);
    addTearDown(DatabaseHelper.closeAndResetDriftDb);
  });

  Widget app(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => UnitService()),
      Provider<IProfileRepository>(
        create: (_) =>
            ProfileRepository(localDataSource: helper.profileLocalDataSource),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SizedBox(width: 320, child: child)),
    ),
  );

  testWidgets('statistics separates lifetime workouts from the last 30 days', (
    tester,
  ) async {
    for (final age in [2, 50]) {
      final log = await WorkoutLocalDataSource.instance.startWorkout(
        routineName: 'Test',
      );
      await (database.update(
        database.workoutLogs,
      )..where((w) => w.localId.equals(log.id!))).write(
        db.WorkoutLogsCompanion(
          status: const drift.Value('completed'),
          startTime: drift.Value(DateTime.now().subtract(Duration(days: age))),
        ),
      );
    }
    await tester.pumpWidget(app(const StatisticsOverviewCard(refreshToken: 0)));
    await tester.pumpAndSettle();
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('1')).dy,
      lessThan(tester.getTopLeft(find.text('2')).dy),
    );
    expect(find.text('—'), findsNWidgets(3));
  });

  testWidgets('refresh keeps nutrition available before the first weight', (
    tester,
  ) async {
    await tester.pumpWidget(app(const NutritionHubScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 450));
    await tester.pumpAndSettle();
    expect(find.text('No active goal'), findsOneWidget);
    final recalculate = find.text('Recalculate now');
    await tester.ensureVisible(recalculate);
    await tester.pumpAndSettle();
    await tester.tap(recalculate);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(recalculate, findsOneWidget);
  });

  testWidgets('offscreen recipe loads current ingredients when reached', (
    tester,
  ) async {
    await database
        .into(database.products)
        .insert(
          const db.ProductsCompanion(
            barcode: drift.Value('rice'),
            name: drift.Value('Basmati'),
            calories: drift.Value(130),
            protein: drift.Value(2.7),
            carbs: drift.Value(28),
            fat: drift.Value(0.3),
            source: drift.Value('base'),
          ),
        );
    for (var i = 0; i < 12; i++) {
      await helper.insertMeal(name: 'Recipe $i', notes: '');
    }
    final id = await helper.insertMeal(name: 'Lunch', notes: '');
    await tester.pumpWidget(app(const NutritionHubScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No active goal'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
    await helper.addMealItem(mealId: id, barcode: 'rice', amount: 100);
    await tester.scrollUntilVisible(
      find.text('Lunch'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Basmati'), findsOneWidget);
  });
  testWidgets('progress shows current, baseline and target and opens details', (
    tester,
  ) async {
    final start = DateTime(2026, 6, 1);
    final goal = Goal(
      id: 'run',
      preset: GoalPreset.loseWeight,
      title: 'Spring training',
      startDate: start,
      createdAt: start,
      updatedAt: start,
      targetValue: 73,
    );
    var taps = 0;
    await tester.pumpWidget(
      app(
        ActiveGoalDashboardWidget(
          goal: goal,
          progress: GoalProgress.calculate(
            goal: goal,
            baselineValue: 85,
            baselineDate: start,
            currentValue: 82,
            currentDate: start.add(const Duration(days: 21)),
          ),
          chartPoints: const [],
          onHeaderTap: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['85.0 kg', '82.0 kg', '73.0 kg', '25%']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Spring training'));
    expect(taps, 1);
  });
}
