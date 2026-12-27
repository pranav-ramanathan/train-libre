import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../services/unit_service.dart';
import '../../../../theme/app_colors.dart';
import '../../../../widgets/common/app_button.dart';
import '../../../../widgets/common/summary_card.dart';
import '../../domain/models/daily_nutrition.dart';

/// The selected diary day's totals. Values stay visible above a target and
/// when no target has been set. Only the length of a meter is capped.
class NutritionSummaryWidget extends StatelessWidget {
  final DailyNutrition nutritionData;
  final bool isExpandedView;
  final String extraNutrient;
  final AppLocalizations l10n;
  final Widget? dayOptions;
  final VoidCallback? onAddFood;

  const NutritionSummaryWidget({
    super.key,
    required this.nutritionData,
    this.isExpandedView = false,
    this.extraNutrient = 'fiber',
    required this.l10n,
    this.dayOptions,
    this.onAddFood,
  });

  @override
  Widget build(BuildContext context) {
    final units = context.watch<UnitService>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final macros = theme.extension<MacroColors>();
    final data = nutritionData;
    final extra = extraNutrient.toLowerCase();
    final stacked =
        MediaQuery.textScalerOf(context).scale(13) > 16 ||
        MediaQuery.sizeOf(context).width < 360;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget meter(num value, num target, Color color, {double height = 6}) {
      final fraction = target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0;
      return ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: fraction, end: fraction),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          builder: (context, progress, _) => LinearProgressIndicator(
            value: progress,
            minHeight: height,
            color: color,
            backgroundColor: colors.onSurface.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      );
    }

    Widget nutrient(
      String label,
      num value,
      num target,
      Color color, {
      String unit = 'g',
    }) {
      final name = Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      );
      final amount = Text(
        '${value.round()}${target > 0 ? ' / ${target.round()}' : ''} $unit',
        textAlign: TextAlign.end,
        style: theme.textTheme.bodySmall?.copyWith(
          fontFamily: 'Geist Mono',
          fontSize: 12,
          color: colors.onSurfaceVariant,
        ),
      );
      return MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(flex: 3, child: name),
                  if (!stacked)
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: meter(value, target, color),
                      ),
                    ),
                  Expanded(flex: 5, child: amount),
                ],
              ),
              if (stacked) ...[
                const SizedBox(height: 6),
                meter(value, target, color),
              ],
            ],
          ),
        ),
      );
    }

    return SummaryCard(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/upstride/shoe.png',
                width: 52,
                height: 52,
                filterQuality: FilterQuality.none,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.calories,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          text: '${data.calories}',
                          style: TextStyle(
                            fontFamily: 'Headline Serif',
                            fontSize: 32,
                            height: 1.12,
                            letterSpacing: -.9,
                            color: colors.onSurface,
                          ),
                          children: [
                            TextSpan(
                              text: data.targetCalories > 0
                                  ? ' / ${data.targetCalories} kcal'
                                  : ' kcal',
                              style: TextStyle(
                                fontFamily: 'Open Runde',
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ?dayOptions,
            ],
          ),
          const SizedBox(height: 14),
          meter(data.calories, data.targetCalories, colors.primary, height: 8),
          const SizedBox(height: 12),
          nutrient(
            l10n.protein,
            data.protein,
            data.targetProtein,
            macros?.protein ?? Colors.red,
          ),
          nutrient(
            l10n.carbs,
            data.carbs,
            data.targetCarbs,
            macros?.carbs ?? Colors.green,
          ),
          nutrient(
            l10n.fat,
            data.fat,
            data.targetFat,
            macros?.fat ?? Colors.purple,
          ),
          nutrient(
            l10n.water,
            units.convertDisplayValue(
              data.water.toDouble(),
              UnitDimension.liquid,
            ),
            units.convertDisplayValue(
              data.targetWater.toDouble(),
              UnitDimension.liquid,
            ),
            macros?.water ?? Colors.blue,
            unit: units.suffixFor(UnitDimension.liquid),
          ),
          if (isExpandedView || extra == 'sugar')
            nutrient(
              l10n.sugar,
              data.sugar,
              data.targetSugar,
              macros?.sugar ?? Colors.pink,
            ),
          if (isExpandedView || (extra != 'sugar' && extra != 'salt'))
            nutrient(
              l10n.fiber,
              data.fiber,
              data.targetFiber,
              macros?.fiber ?? Colors.brown,
            ),
          if (isExpandedView || extra == 'salt')
            nutrient(
              l10n.salt,
              data.salt,
              data.targetSalt,
              macros?.salt ?? Colors.grey,
            ),
          if (isExpandedView)
            nutrient(
              l10n.supplement_caffeine,
              data.caffeine,
              data.targetCaffeine,
              macros?.caffeine ?? Colors.brown,
              unit: 'mg',
            ),
          if (onAddFood != null) ...[
            const SizedBox(height: 12),
            AppButton.primary(
              icon: LucideIcons.plus,
              label: l10n.mealsAddToDiary,
              onPressed: onAddFood,
            ),
          ],
        ],
      ),
    );
  }
}
