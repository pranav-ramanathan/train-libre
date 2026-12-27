// lib/widgets/global_app_bar.dart

import 'package:material_ui/material_ui.dart';

import '../../features/workout/presentation/workout_app_bar_title.dart';

/// Opaque toolbar so scrolling content needs no backdrop pass.
class GlobalAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Simple text title.
  final String? title;

  /// Custom widget for the title area; takes precedence over [title].
  final Widget? titleWidget;

  /// List of actions to display at the end of the bar.
  final List<Widget>? actions;

  /// Custom leading widget; usually a back button or menu icon.
  final Widget? leading;

  /// Whether to automatically show a back button if the route allows it.
  final bool automaticallyImplyLeading;

  /// Keeps the Scaffold's app-bar geometry while allowing an overlay to cover
  /// it visually and receive its pointer events.
  final bool hidden;

  /// Disable on screens that already contain the workout or its full bar.
  final bool showWorkoutShortcut;

  /// Space between the leading widget and the title.
  final double? titleSpacing;

  /// Optional content painted as an extension of the same app bar.
  /// Its height is included in the app bar's layout and hit-test area.
  final Widget? bottom;

  final double bottomHeight;

  const GlobalAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.hidden = false,
    this.showWorkoutShortcut = true,
    this.titleSpacing,
    this.bottom,
    this.bottomHeight = 56,
  }) : assert(
         title == null || titleWidget == null,
         'Cannot provide both a title and a titleWidget',
       );

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom == null ? 0 : bottomHeight));

  @override
  Widget build(BuildContext context) {
    if (hidden) return SizedBox(height: preferredSize.height);

    final theme = Theme.of(context);
    final content =
        titleWidget ??
        Text(
          title ?? '',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        );

    // Visible AppBar content (title, icons, etc.)
    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: Border(
        bottom: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      bottom: bottom == null
          ? null
          : PreferredSize(
              preferredSize: Size.fromHeight(bottomHeight),
              child: SizedBox(
                height: bottomHeight,
                width: double.infinity,
                child: bottom,
              ),
            ),
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: theme.colorScheme.onSurface,
      centerTitle: false,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      titleSpacing: titleSpacing,
      title: showWorkoutShortcut ? WorkoutAppBarTitle(title: content) : content,
      actions: actions,
    );
  }
}
