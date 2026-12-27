import 'package:material_ui/material_ui.dart';

import '../../util/design_constants.dart';

/// Compact section labels keep the heading hierarchy clear on narrow screens.
class AppSectionHeader extends StatelessWidget {
  /// The section title text.
  final String title;

  /// Whether to automatically uppercase the title. Defaults to `true`.
  final bool autoUpperCase;

  /// Optional padding override. Defaults to [DesignConstants.sectionHeaderPadding].
  final EdgeInsetsGeometry? padding;

  /// If true, reduces the top padding to tight spacing (e.g., for the very first section in a screen).
  final bool isFirst;

  /// Optional trailing action widget (e.g. info button or action link).
  final Widget? action;

  /// Vertical alignment of the title and action when an action is present.
  final CrossAxisAlignment actionAlignment;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.autoUpperCase = true,
    this.padding,
    this.isFirst = false,
    this.action,
    this.actionAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayText = autoUpperCase ? title.toUpperCase() : title;

    final resolvedPadding =
        padding ??
        (isFirst
            ? EdgeInsets.only(
                top: 4.0,
                bottom: DesignConstants.sectionHeaderPadding.bottom,
                left: DesignConstants.sectionHeaderPadding.left,
                right: DesignConstants.sectionHeaderPadding.right,
              )
            : DesignConstants.sectionHeaderPadding);

    final titleTextWidget = Text(
      displayText,
      style: theme.textTheme.labelMedium?.copyWith(
        fontSize: 12.0,
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );

    return Padding(
      padding: resolvedPadding,
      child: action == null
          ? Align(alignment: Alignment.centerLeft, child: titleTextWidget)
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: actionAlignment,
              children: [
                Expanded(child: titleTextWidget),
                action!,
              ],
            ),
    );
  }
}
