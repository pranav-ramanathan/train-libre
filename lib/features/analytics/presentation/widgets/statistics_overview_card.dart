import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../data/database_helper.dart';
import '../../../../generated/app_localizations.dart';
import '../../../../services/unit_service.dart';
import '../../../../widgets/common/summary_card.dart';
import '../../../../util/design_constants.dart';
import '../../../statistics/data/macro_analytics_data_adapter.dart';
import '../../../statistics/domain/body_nutrition_analytics_engine.dart';
import '../../../statistics/domain/timeframe_block.dart';
import '../../../statistics/presentation/statistics_formatter.dart';
import '../../../workout/data/sources/workout_local_data_source.dart';
import '../../domain/models/chart_data_point.dart';

class StatisticsOverviewCard extends StatefulWidget {
  const StatisticsOverviewCard({super.key, required this.refreshToken});
  final int refreshToken;

  @override
  State<StatisticsOverviewCard> createState() => _StatisticsOverviewCardState();
}

class _StatisticsOverviewCardState extends State<StatisticsOverviewCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late Future<_Overview> _future;
  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant StatisticsOverviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) _future = _load();
  }

  Future<_Overview> _load() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - 29);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final range = DateTimeRange(start: start, end: end);
    final bodyRange = TimeframeBlock.month.getRollingBounds();
    final results = await Future.wait<Object>([
      WorkoutLocalDataSource.instance.getOverviewTotals(now),
      const MacroAnalyticsDataAdapter().fetchSummary(range: range),
      DatabaseHelper.instance.getChartDataForTypeAndRange('weight', bodyRange),
    ]);
    final workouts =
        results[0]
            as ({
              int workouts,
              int recentWorkouts,
              DateTime? firstWorkout,
              int sets,
              int seconds,
              double volume,
            });
    final nutrition = results[1] as MacroPeriodSummary;
    final weights = results[2] as List<ChartDataPoint>;
    return _Overview(
      workouts,
      nutrition,
      BodyNutritionAnalyticsEngine.computeWeightChangeKg(
        range: bodyRange,
        weightPoints: weights,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    final units = context.watch<UnitService>();
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    return FutureBuilder<_Overview>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => _future = _load()),
            child: Text(l10n.retry),
          );
        }
        final data = snapshot.data;
        final theme = Theme.of(context);
        final muted = theme.colorScheme.onSurfaceVariant;
        final workouts = data?.workouts;
        final nutrition = data?.nutrition;
        final hasMeals = (nutrition?.trackedDays ?? 0) > 0;
        final locale = Localizations.localeOf(context).toString();
        String weight(double value, {int digits = 0}) {
          final display = units.convertDisplayValue(
            value,
            UnitDimension.weight,
          );
          if (units.isMetric && display.abs() >= 10000 && digits == 0) {
            final tons = NumberFormat.decimalPatternDigits(
              locale: locale,
              decimalDigits: 1,
            ).format(display / 1000);
            return '$tons t';
          }
          final formatted = digits == 0
              ? NumberFormat.decimalPattern(locale).format(display.round())
              : NumberFormat.decimalPatternDigits(
                  locale: locale,
                  decimalDigits: digits,
                ).format(display);
          return '$formatted ${units.suffixFor(UnitDimension.weight)}';
        }

        final delta = data?.weightChange;
        final hours = NumberFormat.decimalPatternDigits(
          locale: locale,
          decimalDigits: 1,
        ).format((workouts?.seconds ?? 0) / 3600);
        final first = workouts?.firstWorkout;

        Widget metric(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'Geist Mono',
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        );
        const gap = SizedBox(width: DesignConstants.spacingM);
        return SummaryCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(20),
          child: Skeletonizer(
            enabled: data == null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/upstride/chart.png',
                      filterQuality: FilterQuality.none,
                      width: 48,
                      height: 48,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.statisticsOverviewTitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: muted,
                            ),
                          ),
                          Text(
                            l10n.statisticsOverview30Days,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: 'Headline Serif',
                              fontWeight: FontWeight.w500,
                              fontSize: 28,
                              letterSpacing: -0.7,
                              height: 1.12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    metric(
                      l10n.statisticsOverviewWorkouts,
                      number.format(workouts?.recentWorkouts ?? 0),
                    ),
                    gap,
                    metric(
                      l10n.statisticsOverviewWeightChange,
                      delta == null
                          ? '—'
                          : StatisticsPresentationFormatter.formatLocalizedWeightChange(
                              delta,
                              units,
                              locale: locale,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: DesignConstants.spacingM),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    metric(
                      l10n.statisticsOverviewCalories,
                      hasMeals
                          ? '${number.format(nutrition!.avgCalories)} kcal'
                          : '—',
                    ),
                    gap,
                    metric(
                      l10n.statisticsOverviewProtein,
                      hasMeals
                          ? '${number.format(nutrition!.avgProtein.round())} g'
                          : '—',
                    ),
                  ],
                ),
                const Divider(height: 32),
                Text(
                  first == null
                      ? l10n.statisticsOverviewAllTime
                      : l10n.statisticsOverviewSince(
                          DateFormat.yMMMd(locale).format(first),
                        ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: DesignConstants.spacingS),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    metric(
                      l10n.statisticsOverviewTotalWorkouts,
                      number.format(workouts?.workouts ?? 0),
                    ),
                    gap,
                    metric(
                      l10n.statisticsOverviewVolume,
                      weight(workouts?.volume ?? 0),
                    ),
                  ],
                ),
                const SizedBox(height: DesignConstants.spacingS),
                Text(
                  '${number.format(workouts?.sets ?? 0)} ${l10n.statisticsOverviewSets} · $hours h',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Overview {
  const _Overview(this.workouts, this.nutrition, this.weightChange);
  final ({
    int workouts,
    int recentWorkouts,
    DateTime? firstWorkout,
    int sets,
    int seconds,
    double volume,
  })
  workouts;
  final MacroPeriodSummary nutrition;
  final double? weightChange;
}
