// lib/features/profile/presentation/widgets/active_goal_dashboard_widget.dart

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../services/unit_service.dart';
import '../../../../util/design_constants.dart';
import '../../../../widgets/common/app_button.dart';
import '../../../../widgets/common/app_section_header.dart';
import '../../../../widgets/common/summary_card.dart';
import '../../domain/models/goal_model.dart';
import '../../domain/models/goal_progress.dart';
import '../../../analytics/domain/models/chart_data_point.dart';
import '../add_measurement_screen.dart';
import '../create_goal_flow.dart';
import 'measurement_chart_widget.dart';

/// A goal summary with progress, measurements and a trajectory chart.
///
/// Used both directly in [NutritionHubScreen] (without action buttons) and in
/// [GoalDetailScreen] (with action buttons).
class ActiveGoalDashboardWidget extends StatelessWidget {
  final Goal? goal;
  final GoalProgress? progress;
  final List<ChartDataPoint> chartPoints;
  final VoidCallback? onRefresh;
  final Future<void> Function()? onBaselineRecorded;
  final VoidCallback? onHeaderTap;
  final bool bleedChartToEdges;
  final Widget? bottomActions;

  const ActiveGoalDashboardWidget({
    super.key,
    required this.goal,
    required this.progress,
    required this.chartPoints,
    this.onRefresh,
    this.onBaselineRecorded,
    this.onHeaderTap,
    this.bleedChartToEdges = false,
    this.bottomActions,
  });

  String _presetLabel(BuildContext context, GoalPreset preset) {
    final l10n = AppLocalizations.of(context)!;
    switch (preset) {
      case GoalPreset.loseWeight:
        return l10n.goalPresetLoseWeight;
      case GoalPreset.gainWeight:
        return l10n.goalPresetGainWeight;
      case GoalPreset.maintainWeight:
        return l10n.goalPresetMaintainWeight;
      case GoalPreset.recomposition:
        return l10n.goalPresetRecomposition;
      case GoalPreset.custom:
        return l10n.goalPresetCustom;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final unitService = context.watch<UnitService>();

    String formatWeight(double? val) {
      if (val == null) return '--';
      final disp = unitService.convertDisplayValue(val, UnitDimension.weight);
      final unit = unitService.unitString(UnitDimension.weight);
      return '${disp.toStringAsFixed(1)} $unit';
    }

    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );

    final headline = theme.textTheme.headlineSmall?.copyWith(
      fontFamily: 'Headline Serif',
      fontWeight: FontWeight.w500,
      fontSize: 28,
      height: 1.12,
      letterSpacing: -0.7,
    );
    final muted = theme.colorScheme.onSurfaceVariant;
    final artwork = Image.asset(
      'assets/upstride/apple.png',
      width: 48,
      height: 48,
      filterQuality: FilterQuality.none,
      excludeFromSemantics: true,
    );
    final activeGoal = goal;
    if (activeGoal == null) {
      return SummaryCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                artwork,
                const SizedBox(width: 14),
                Expanded(child: Text(l10n.noActiveGoalTitle, style: headline)),
              ],
            ),
            const SizedBox(height: DesignConstants.spacingM),
            Text(
              l10n.noActiveGoalDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            AppButton.primary(
              label: l10n.createGoalTitle,
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CreateGoalFlow()),
                );
                if (result == true) onRefresh?.call();
              },
            ),
          ],
        ),
      );
    }

    final isWaiting = progress?.state == GoalProgressState.waitingForBaseline;
    final isActive = activeGoal.status == GoalStatus.active;
    final isRetired = activeGoal.status == GoalStatus.retired;
    final statusMessage = switch (progress?.state) {
      GoalProgressState.targetMet => l10n.goalJourneyTargetReached,
      GoalProgressState.maintenanceStable => l10n.goalMaintenanceStable,
      GoalProgressState.maintenanceDrifting => l10n.goalMaintenanceDrifting,
      GoalProgressState.waitingForBaseline =>
        l10n.goalWaitingForBaselineCalloutTitle,
      _ => l10n.goalJourneyInProgress,
    };

    final fraction =
        (progress?.progressPercentage ??
                (progress?.isInToleranceBand == true ? 1.0 : 0.0))
            .clamp(0.0, 1.0);
    final delta = progress?.deltaSinceStart;
    final caption = theme.textTheme.bodySmall?.copyWith(color: muted);
    Widget measurement(String label, String value, String? date) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: caption),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (date != null) Text(date, style: caption),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SummaryCard(
          padding: const EdgeInsets.all(20),
          margin: EdgeInsets.zero,
          onTap: onHeaderTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  artwork,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isActive
                              ? l10n.goalStatusActive
                              : (isRetired
                                    ? l10n.goalStatusRetired
                                    : l10n.goalStatusSuperseded),
                          style: caption,
                        ),
                        Text(
                          activeGoal.title.isNotEmpty
                              ? activeGoal.title
                              : _presetLabel(context, activeGoal.preset),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: headline,
                        ),
                      ],
                    ),
                  ),
                  if (onHeaderTap != null)
                    Icon(LucideIcons.chevron_right, size: 18, color: muted),
                ],
              ),
              if (activeGoal.reason?.trim().isNotEmpty == true) ...[
                const SizedBox(height: DesignConstants.spacingS),
                Text(
                  '“${activeGoal.reason!.trim()}”',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: muted,
                  ),
                ),
              ],
              const Divider(height: 32),
              Text(l10n.goalCurrentHeader, style: caption),
              Wrap(
                spacing: DesignConstants.spacingM,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    formatWeight(progress?.currentValue),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'Geist Mono',
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  if (delta != null)
                    Text(
                      '${delta >= 0 ? '+' : ''}${formatWeight(delta)}',
                      style: caption,
                    ),
                ],
              ),
              if (progress != null && !isWaiting) ...[
                const SizedBox(height: DesignConstants.spacingM),
                LinearProgressIndicator(
                  borderRadius: BorderRadius.circular(4),
                  semanticsLabel: l10n.goalProgressSectionTitle,
                  minHeight: 6,
                  value: fraction,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
                const SizedBox(height: DesignConstants.spacingS),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        progress!.remainingDistance != null &&
                                progress!.state == GoalProgressState.inProgress
                            ? l10n.goalRemainingDistanceLabel(
                                formatWeight(progress!.remainingDistance),
                              )
                            : statusMessage,
                        style: caption,
                      ),
                    ),
                    Text(
                      '${(fraction * 100).round()}%',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontFamily: 'Geist Mono',
                      ),
                    ),
                  ],
                ),
              ] else
                Text(statusMessage, style: caption),
              const SizedBox(height: DesignConstants.spacingL),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  measurement(
                    l10n.goalBaselineHeader,
                    formatWeight(progress?.baselineValue),
                    progress?.baselineDate == null
                        ? null
                        : dateFormat.format(progress!.baselineDate!),
                  ),
                  const SizedBox(width: DesignConstants.spacingM),
                  measurement(
                    l10n.goalTargetHeader,
                    activeGoal.targetValue == null
                        ? (activeGoal.isMaintenanceOrRecomp
                              ? l10n.goalMaintainCorridor
                              : l10n.goalDirectionalOnly)
                        : formatWeight(activeGoal.targetValue),
                    activeGoal.targetDate == null
                        ? l10n.goalNoTargetDateShort
                        : dateFormat.format(activeGoal.targetDate!),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DesignConstants.spacingL),
        // The first missing measurement is the only action shown in this state.
        if (isWaiting) ...[
          Container(
            padding: const EdgeInsets.all(DesignConstants.spacingM),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(
                DesignConstants.borderRadiusM,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.goalWaitingForBaselineCalloutDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: DesignConstants.spacingM),
                AppButton.primary(
                  label: l10n.recordFirstMeasurementButton,
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AddMeasurementScreen(),
                      ),
                    );
                    if (onBaselineRecorded != null) {
                      await onBaselineRecorded!();
                    } else {
                      onRefresh?.call();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: DesignConstants.spacingL),
        ],

        // Visual Chart View
        if (chartPoints.isNotEmpty) ...[
          AppSectionHeader(
            title: l10n.goalWeightHistoryChartTitle,
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: DesignConstants.spacingS),
          Builder(
            builder: (context) {
              final startWeight =
                  progress?.baselineValue ?? chartPoints.first.value;
              final targetDate =
                  activeGoal.targetDate ??
                  activeGoal.startDate.add(const Duration(days: 84));
              final domainEnd = targetDate.isAfter(DateTime.now())
                  ? targetDate
                  : DateTime.now().add(const Duration(days: 7));
              final targetWeight = activeGoal.targetValue ?? startWeight;

              final chart = SizedBox(
                height: 250,
                child: MeasurementChartWidget.fromData(
                  dataPoints: chartPoints,
                  axisMode: MeasurementChartAxisMode.day,
                  domainDateRange: DateTimeRange(
                    start: activeGoal.startDate,
                    end: domainEnd,
                  ),
                  trajectoryStart: ChartDataPoint(
                    date: activeGoal.startDate,
                    value: startWeight,
                  ),
                  trajectoryEnd: ChartDataPoint(
                    date: targetDate,
                    value: targetWeight,
                  ),
                  unit: unitService.unitString(UnitDimension.weight),
                  emptyStateLabel: l10n.emptyStateMeasurements,
                  edgeToEdge: true,
                  smoothWeightTrend: true,
                ),
              );

              if (bleedChartToEdges) {
                return SizedBox(
                  height: 250,
                  child: OverflowBox(
                    maxWidth: MediaQuery.of(context).size.width,
                    minWidth: MediaQuery.of(context).size.width,
                    alignment: Alignment.center,
                    child: chart,
                  ),
                );
              }

              return chart;
            },
          ),
          const SizedBox(height: DesignConstants.spacingL),
        ],

        if (bottomActions != null) ...[bottomActions!],
      ],
    );
  }
}
