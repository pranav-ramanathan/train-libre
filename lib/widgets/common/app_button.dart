import 'package:material_ui/material_ui.dart';

import '../../services/haptic_feedback_service.dart';

enum AppButtonVariant { primary, secondary, danger }

enum AppButtonSize { regular, medium, small }

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? tooltip;
  final String? semanticsLabel;
  final AppButtonVariant variant;
  final bool isLoading;
  final AppButtonSize size;

  const AppButton.primary({
    super.key,
    required this.label,
    this.tooltip,
    this.semanticsLabel,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.size = AppButtonSize.regular,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    this.tooltip,
    this.semanticsLabel,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.size = AppButtonSize.regular,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.danger({
    super.key,
    required this.label,
    this.tooltip,
    this.semanticsLabel,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.size = AppButtonSize.regular,
  }) : variant = AppButtonVariant.danger;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _controller.reset();
  }

  @override
  void didUpdateWidget(AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading || widget.onPressed == null) _controller.reset();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onPressed != null && !widget.isLoading) {
      if (!_reduceMotion) _controller.forward();
      if (widget.variant == AppButtonVariant.danger) {
        HapticFeedbackService.instance.chartSelectionFeedback();
      } else {
        HapticFeedbackService.instance.lightImpact();
      }
    }
  }

  void _handleTapUp(TapUpDetails _) {
    if (!_controller.isDismissed) _controller.reverse();
  }

  void _handleTapCancel() {
    if (!_controller.isDismissed) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isEnabled = widget.onPressed != null && !widget.isLoading;
    final (background, foreground) = switch (widget.variant) {
      AppButtonVariant.primary => (colors.primary, colors.onPrimary),
      AppButtonVariant.danger => (colors.error, colors.onError),
      AppButtonVariant.secondary => (colors.surface, colors.onSurface),
    };
    final foregroundColor = isEnabled
        ? foreground
        : colors.onSurface.withValues(alpha: 0.46);

    // ── Size tokens ─────────────────────────────────────────────────────────
    final double height;
    final EdgeInsets padding;
    final TextStyle? textStyle;
    final double iconSize;
    final double progressSize;
    switch (widget.size) {
      case AppButtonSize.regular:
        height = 48.0;
        padding = const EdgeInsets.symmetric(horizontal: 16.0);
        textStyle = theme.textTheme.titleMedium;
        iconSize = 20.0;
        progressSize = 18.0;
        break;
      case AppButtonSize.medium:
        height = 40.0;
        padding = const EdgeInsets.symmetric(horizontal: 12.0);
        textStyle = theme.textTheme.labelMedium;
        iconSize = 18.0;
        progressSize = 16.0;
        break;
      case AppButtonSize.small:
        height = 32.0;
        padding = const EdgeInsets.symmetric(horizontal: 8.0);
        textStyle = theme.textTheme.labelMedium;
        iconSize = 16.0;
        progressSize = 14.0;
        break;
    }

    final isIconOnly = widget.label.isEmpty && widget.icon != null;
    final contentPadding = isIconOnly
        ? EdgeInsets.symmetric(horizontal: (height - iconSize) / 2)
        : padding;

    const double radius = 14.0;

    // ── Build the button label/icon row ─────────────────────────────────────
    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: progressSize,
            height: progressSize,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: foregroundColor,
            ),
          ),
          const SizedBox(width: 8.0),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, color: foregroundColor, size: iconSize),
          if (widget.label.isNotEmpty) const SizedBox(width: 8.0),
        ],
        if (widget.label.isNotEmpty)
          Flexible(
            child: Text(
              widget.label,
              style: textStyle?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );

    final buttonContent = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: contentPadding,
      decoration: BoxDecoration(
        color: isEnabled
            ? background
            : colors.onSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(radius),
        border: widget.variant == AppButtonVariant.secondary
            ? Border.all(color: colors.outlineVariant)
            : null,
      ),
      child: labelRow,
    );

    // ── Semantics + gesture + animation ─────────────────────────────────────
    final String semanticLabelStr =
        widget.semanticsLabel ?? widget.tooltip ?? widget.label;

    Widget semanticButton = Semantics(
      label: semanticLabelStr,
      button: true,
      excludeSemantics: true,
      onTap: isEnabled ? widget.onPressed : null,
      enabled: isEnabled,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: isEnabled ? widget.onPressed : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) =>
              Transform.scale(scale: _scaleAnimation.value, child: child),
          child: buttonContent,
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(
        excludeFromSemantics: true,
        message: widget.tooltip!,
        child: semanticButton,
      );
    }
    return semanticButton;
  }
}
