import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../data/database_helper.dart';
import '../ai_assistant/data/assistant_diary_actions.dart';
import '../ai_assistant/domain/assistant_data_request.dart';
import '../diary/domain/models/macro_entry.dart';
import '../diary/domain/repositories/diary_repository.dart';
import '../sharing/share_link_codec.dart';
import '../sharing/share_link_repository.dart';
import '../workout/data/sources/workout_local_data_source.dart';
import '../workout/domain/models/routine.dart';
import '../workout/domain/repositories/workout_repository.dart';

/// The caller must obtain user approval before dispatching changes.
Future<Object?> handleFitnessTool(
  BuildContext context,
  String tool,
  Map<String, dynamic> args,
) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  switch (tool) {
    case 'get_weight_history':
      final days = args['days'] ?? 30;
      if (days is! int || days < 1 || days > 365) {
        throw const FormatException('Expected 1–365 days.');
      }
      return _weights(
        context.read<IWorkoutRepository>(),
        _offset(today, 1 - days),
        today,
      );
    case 'get_daily_nutrition':
      final day = _day(args['date'], today);
      return (await _nutrition(
        context.read<IDiaryRepository>(),
        day,
        day,
      )).single;
    case 'get_weekly_progress':
      final start = _day(args['startDate'], _offset(today, -6));
      final end = _offset(start, 6);
      final workouts = context.read<IWorkoutRepository>();
      final diary = context.read<IDiaryRepository>();
      final logs = await workouts.getWorkoutLogsForDateRange(start, end);
      return {
        'startDate': _date(start),
        'endDate': _date(end),
        'weights': await _weights(workouts, start, end),
        'nutrition': await _nutrition(diary, start, end),
        'completedWorkouts': [
          for (final log in logs)
            {
              'name': log.routineName,
              'started': log.startTime.toIso8601String(),
              'ended': log.endTime?.toIso8601String(),
              'sets': [
                for (final set in log.sets)
                  {
                    'name': set.exerciseName,
                    'weightKg': set.weightKg,
                    'reps': set.reps,
                    'durationSeconds': set.durationSeconds,
                    'distanceKm': set.distanceKm,
                  },
              ],
            },
        ],
        'routines': [
          for (final routine
              in await workouts.watchAllRoutinesWithDetails().first)
            _routine(routine),
        ],
      };
    case 'log_meal':
      final date = _day(args['date'], today);
      final name = args['name'];
      if (name is! String || name.trim().isEmpty || name.length > 200) {
        throw const FormatException('Invalid meal name.');
      }
      final entry = MacroEntry(
        id: const Uuid().v4(),
        name: name.trim(),
        timestamp: date == today
            ? now
            : DateTime(date.year, date.month, date.day, 12),
        mealType: 'mealtypeSnack',
        calories: _amount(args['calories']),
        protein: _amount(args['proteinG']),
        carbs: _amount(args['carbsG'] ?? 0),
        fat: _amount(args['fatG'] ?? 0),
        calculatedNutrient: 'calories',
      );
      await context.read<IDiaryRepository>().insertMacroEntry(entry);
      return {
        'id': entry.id,
        'name': entry.name,
        'date': _date(date),
        'mealType': entry.mealType,
      };
    case 'create_workout_plan':
      final plan = ShareLinkPayload.fromJson(
        args['plan'] as Map<String, dynamic>,
      );
      final id = await const ShareLinkRepository().importPlan(plan);
      return {'planId': id, 'name': plan.name, 'active': false};
    case 'update_exercise_targets':
      return _updateTargets(args);
    default:
      throw const FormatException('Unsupported fitness tool.');
  }
}

double _amount(Object? value) {
  if (value is! num || !value.isFinite || value < 0) {
    throw const FormatException('Invalid nutrient amount.');
  }
  return value.toDouble();
}

DateTime _offset(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String _date(DateTime date) => date.toIso8601String().split('T').first;

DateTime _day(Object? value, DateTime fallback) {
  if (value == null) return fallback;
  final date = value is String ? DateTime.tryParse(value) : null;
  if (date == null || _date(date) != value) {
    throw const FormatException('Expected a valid YYYY-MM-DD date.');
  }
  return date;
}

Future<List<Map<String, Object>>> _weights(
  IWorkoutRepository workouts,
  DateTime start,
  DateTime end,
) async {
  final history = await workouts.getBodyweightHistory();
  final until = _offset(end, 1);
  return [
    for (final row in history.entries)
      if (!row.date.isBefore(start) && row.date.isBefore(until))
        {'date': _date(row.date.toLocal()), 'kg': row.kg},
  ];
}

Future<List<Map<String, dynamic>>> _nutrition(
  IDiaryRepository diary,
  DateTime start,
  DateTime end,
) async {
  final result =
      await AssistantDiaryActions(
        diary,
        database: DatabaseHelper.instance.dbInstance,
      ).read(
        AssistantDataCategory.nutrition,
        AssistantDateScope(start, end, 'fitness'),
      );
  return result.records;
}

// Use the routine-exercise association, since a routine may repeat a movement.
Map<String, dynamic> _routine(Routine routine) {
  final rows = ShareLinkCodec.forRoutine(routine).data['exercises'] as List;
  return {
    'routineId': routine.id.toString(),
    'name': routine.name,
    'exercises': [
      for (var i = 0; i < rows.length; i++)
        {
          'exerciseId': routine.exercises[i].id.toString(),
          'name': rows[i]['name'],
          'sets': rows[i]['sets'],
        },
    ],
  };
}

Future<Map<String, dynamic>> _updateTargets(Map<String, dynamic> args) async {
  final routineId = int.parse(args['routineId'] as String);
  final exerciseId = int.parse(args['exerciseId'] as String);
  final sets = args['sets'] as List;
  if (sets.isEmpty) throw const FormatException('Provide at least one set.');
  ShareLinkPayload.fromJson({
    'v': 1,
    't': 'routine',
    'n': 'Targets',
    'd': {
      'exercises': [
        {'name': 'Target', 'sets': sets},
      ],
    },
  });
  final templates = ShareLinkRepository.parseSetTemplates(sets);
  final source = WorkoutLocalDataSource.instance;
  return DatabaseHelper.instance.dbInstance.transaction(() async {
    final routine = await source.getRoutineById(routineId);
    if (routine == null || !routine.exercises.any((e) => e.id == exerciseId)) {
      throw const FormatException('Exercise not found in this routine.');
    }
    await source.replaceSetTemplatesForExercise(exerciseId, templates);
    return _routine((await source.getRoutineById(routineId))!);
  });
}
