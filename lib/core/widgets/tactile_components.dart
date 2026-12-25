import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/vocabloom_theme.dart';

/// Signature tactile 3D button with crisp bottom ledge and responsive press feedback.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.onLongPress,
    this.color = VocabloomColors.primaryBlue,
    this.ledgeColor = VocabloomColors.primaryBlueShadow,
    this.foregroundColor = Colors.white,
    this.borderRadius = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    this.ledgeHeight = 4,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Widget child;
  final Color color;
  final Color ledgeColor;
  final Color foregroundColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double ledgeHeight;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final activeLedge = _enabled ? (_pressed ? 1.0 : widget.ledgeHeight) : 0.0;
    final topOffset = _enabled
        ? (_pressed ? widget.ledgeHeight - 1.0 : 0.0)
        : widget.ledgeHeight;
    final bgColor = _enabled ? widget.color : const Color(0xFFCBD5E1);
    final shadowColor = _enabled ? widget.ledgeColor : const Color(0xFF94A3B8);

    final content = AnimatedContainer(
      duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
          ? Duration.zero
          : const Duration(milliseconds: 80),
      margin: EdgeInsets.only(top: topOffset),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: _enabled ? null : Border.all(color: const Color(0xFFB4C0CF)),
        boxShadow: _enabled
            ? [
                BoxShadow(
                  color: shadowColor,
                  offset: Offset(0, activeLedge),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: _enabled ? widget.foregroundColor : const Color(0xFF475569),
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.1,
        ),
        child: IconTheme.merge(
          data: IconThemeData(
            color: _enabled ? widget.foregroundColor : const Color(0xFF475569),
          ),
          child: Center(child: widget.child),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      child: FocusableActionDetector(
        enabled: _enabled,
        shortcuts: _enabled
            ? const {
                SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
              }
            : const {},
        actions: _enabled
            ? {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onPressed?.call();
                    return null;
                  },
                ),
              }
            : const {},
        child: GestureDetector(
          onTapDown: _enabled
              ? (_) {
                  setState(() => _pressed = true);
                  HapticFeedback.selectionClick();
                }
              : null,
          onTapUp: _enabled
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onPressed?.call();
                }
              : null,
          onLongPress: _enabled && widget.onLongPress != null
              ? () {
                  setState(() => _pressed = false);
                  HapticFeedback.mediumImpact();
                  widget.onLongPress?.call();
                }
              : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          child: MouseRegion(
            cursor: _enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Clean card surface with ultra-soft shadow and subtle hairline border.
class ElevatedSurface extends StatelessWidget {
  const ElevatedSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 22,
    this.color,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? palette.border),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Minimal inline status dot + plain text — avoids noisy pill badge clutter.
class StageDotLabel extends StatelessWidget {
  const StageDotLabel({super.key, required this.stage, this.fontSize = 12});

  final String stage;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final color = VocabloomColors.stageColor(stage);

    return Semantics(
      container: true,
      label: VocabloomColors.stageShortLabel(stage),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            VocabloomColors.stageShortLabel(stage),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Constrains page width cleanly across mobile phones and wide desktop/web screens.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 840,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
