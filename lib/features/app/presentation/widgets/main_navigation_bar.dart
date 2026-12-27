import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../../generated/app_localizations.dart';
import '../../../../util/design_constants.dart';
import '../../../../util/glass_preferences.dart';

/// The shared four-tab navigation surface used by the app and its preview.
class MainNavigationBar extends StatelessWidget {
  const MainNavigationBar({
    this.glassPreview = false,
    required this.selectedIndex,
    required this.onTabSelected,
    this.diaryKey,
    this.workoutKey,
    this.statisticsKey,
    this.nutritionKey,
    super.key,
  });

  final bool glassPreview;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final Key? diaryKey;
  final Key? workoutKey;
  final Key? statisticsKey;
  final Key? nutritionKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      (l10n.diary, LucideIcons.notebook, diaryKey),
      (l10n.workout, LucideIcons.dumbbell, workoutKey),
      (l10n.statistics, LucideIcons.chart_no_axes_column, statisticsKey),
      (l10n.nutrition, LucideIcons.utensils, nutritionKey),
    ];
    if (!glassPreview) {
      final colors = theme.colorScheme;
      return Row(
        children: [
          for (final (index, (label, icon, key)) in tabs.indexed)
            Expanded(
              child: Semantics(
                key: key,
                button: true,
                selected: index == selectedIndex,
                child: InkWell(
                  onTap: () => onTabSelected(index),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    decoration: BoxDecoration(
                      color: index == selectedIndex
                          ? colors.primary.withValues(
                              alpha: isDark ? 0.18 : 0.10,
                            )
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 21,
                          color: index == selectedIndex
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 3),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              maxLines: 1,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11,
                                fontWeight: index == selectedIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: index == selectedIndex
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    final preferences = GlassPreferences.of(context);
    return GlassTabBar.bottom(
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
      barHeight: DesignConstants.bottomNavigationBarHeight,
      barBorderRadius: GlassDefaults.capsuleRadius,
      indicatorBorderRadius: GlassDefaults.capsuleRadius,
      tabWidth: null,
      horizontalPadding: 0,
      verticalPadding: 0,
      quality: DesignConstants.defaultGlassQuality,
      indicatorExpansion: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      selectedIconColor: theme.colorScheme.primary,
      unselectedIconColor: isDark ? Colors.white : Colors.black,
      indicatorColor: DesignConstants.floatingBarPillColor(isDark),
      settings: preferences.apply(
        DesignConstants.liquidGlassSettings(isDark),
        premium: true,
      ),
      tabs: [
        for (final (label, icon, key) in tabs)
          GlassTab(
            label: label,
            icon: Icon(icon, key: key),
            activeIcon: Icon(icon),
          ),
      ],
    );
  }
}
