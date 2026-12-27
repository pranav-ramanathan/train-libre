import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:train_libre/data/database_helper.dart';
import 'package:train_libre/data/drift_database.dart' show AppDatabase;
import 'package:train_libre/features/diary/data/nutrition_repository.dart';
import 'package:train_libre/features/diary/data/sources/diary_local_data_source.dart';
import 'package:train_libre/features/diary/domain/repositories/diary_repository.dart';
import 'package:train_libre/features/fitness_mcp/handlers.dart';
import 'package:train_libre/features/workout/data/sources/workout_local_data_source.dart';
import 'package:train_libre/features/workout/data/workout_repository.dart';
import 'package:train_libre/features/workout/domain/repositories/workout_repository.dart';

void main() {
  testWidgets('fitness tools round-trip real diary and routine records', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    DatabaseHelper.setDriftDb(db);
    late BuildContext context;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<IDiaryRepository>.value(
            value: NutritionRepository(
              localDataSource: DiaryLocalDataSource(db),
            ),
          ),
          Provider<IWorkoutRepository>.value(
            value: WorkoutRepository(
              localDataSource: WorkoutLocalDataSource(db),
            ),
          ),
        ],
        child: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );
    Future<dynamic> call(String tool, [Map<String, dynamic> args = const {}]) =>
        handleFitnessTool(context, tool, args);
    await tester.runAsync(() async {
      try {
        expect(await call('get_weight_history'), isEmpty);
        await expectLater(
          call('get_daily_nutrition', {'date': '2026-02-31'}),
          throwsFormatException,
        );
        await call('log_meal', {
          'name': 'Yoghurt',
          'calories': 140,
          'proteinG': 18,
        });
        final nutrition = await call('get_daily_nutrition');
        expect(nutrition['proteinGrams'], 18);
        expect(nutrition['caloriesKcal'], 140);
        final plan = await call('create_workout_plan', {
          'plan': {
            'v': 1,
            't': 'plan',
            'n': 'Example',
            'd': {
              'kind': 'sequence',
              'days': [
                {
                  'v': 1,
                  't': 'routine',
                  'n': 'Monday',
                  'd': {
                    'exercises': [
                      {
                        'name': 'Test exercise',
                        'sets': [
                          {'type': 'normal', 'reps': '8'},
                        ],
                      },
                    ],
                  },
                },
              ],
            },
          },
        });
        expect(plan['active'], isFalse);
        final weekly = await call('get_weekly_progress');
        final routine = weekly['routines'].single;
        final args = <String, dynamic>{
          'routineId': routine['routineId'],
          'exerciseId': routine['exercises'].single['exerciseId'],
          'sets': [
            {'type': 'normal', 'reps': '10-12'},
          ],
        };
        await expectLater(
          call('update_exercise_targets', {...args, 'routineId': '9999'}),
          throwsFormatException,
        );
        final updated = await call('update_exercise_targets', args);
        expect(updated['exercises'].single['sets'].single['repMax'], 12);
      } finally {
        await DatabaseHelper.closeAndResetDriftDb();
      }
    });
  });
}
