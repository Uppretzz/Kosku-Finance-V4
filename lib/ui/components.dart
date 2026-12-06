import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/money.dart';

const Color ink = Color(0xFF111111);
const Color muted = Color(0xFF777777);
const Color incomeGreen = Color(0xFF16865B);
const Color expenseRed = Color(0xFFD64A4A);

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.color,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) {
        final settings = AppSettings.instance;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final base = color ?? Theme.of(context).colorScheme.surface;
        final opacity = settings.surfaceGlassEnabled
            ? settings.surfaceTransparency
            : 0.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: settings.surfaceGlassEnabled ? settings.surfaceBlur : 0,
              sigmaY: settings.surfaceGlassEnabled ? settings.surfaceBlur : 0,
            ),
            child: Stack(
              children: [
                Container(
                  padding: padding,
                  decoration: BoxDecoration(
                    color: settings.surfaceGlassEnabled
                        ? base.withValues(
                            alpha: (0.92 - opacity)
                                .clamp(0.68, 0.96)
                                .toDouble(),
                          )
                        : base,
                    borderRadius: BorderRadius.circular(radius),
                    border: border
                        ? Border.all(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(
                                  alpha: settings.surfaceGlassEnabled
                                      ? 0.04 + settings.surfaceBorder * 0.12
                                      : 0.06,
                                ),
                          )
                        : null,
                    gradient: settings.surfaceGlassEnabled
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(
                                alpha: settings.surfaceReflection *
                                    (isDark ? 0.06 : 0.14),
                              ),
                              base.withValues(alpha: 0),
                              base,
                            ],
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.14 : 0.035,
                        ),
                        blurRadius: 20,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: child,
                ),
                if (settings.surfaceGlassEnabled &&
                    settings.surfaceDistortion > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: GlassRefractionPainter(
                          strength: settings.surfaceDistortion,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class GlassAction extends StatelessWidget {
  const GlassAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.compact = false,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) {
        final settings = AppSettings.instance;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
        return ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: settings.buttonGlassEnabled ? settings.buttonBlur : 0,
              sigmaY: settings.buttonGlassEnabled ? settings.buttonBlur : 0,
            ),
            child: Material(
              color: primary
                  ? Theme.of(context).colorScheme.primary
                  : bg.withValues(
                      alpha: settings.buttonGlassEnabled
                          ? (1.0 - settings.buttonTransparency)
                              .clamp(0.25, 1.0)
                              .toDouble()
                          : 1,
                    ),
              child: InkWell(
                onTap: onTap,
                child: Stack(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 12 : 16,
                        vertical: compact ? 12 : 15,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: settings.buttonGlassEnabled
                                ? settings.buttonBorder * 0.25
                                : 0.04,
                          ),
                        ),
                        gradient: settings.buttonGlassEnabled
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: settings.buttonReflection * 0.22,
                                  ),
                                  Colors.transparent,
                                ],
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 18,
                            color: primary
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                          if (!compact) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                label,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: primary
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (settings.buttonGlassEnabled &&
                        settings.buttonDistortion > 0)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: GlassRefractionPainter(
                              strength: settings.buttonDistortion,
                              isDark: isDark,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          ?trailing,
        ],
      );
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {super.key, this.style, this.color});

  final num value;
  final TextStyle? style;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        Money.format(value),
        style: style ??
            Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            Icon(
              icon,
              size: 40,
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant
                  .withValues(alpha: 0.55),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
}

class PagePadding extends StatelessWidget {
  const PagePadding({super.key, required this.child, this.bottom = 22});

  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, bottom),
          child: child,
        ),
      );
}

/// A custom capsule toggle rendered with the app's Liquid Glass language.
class LiquidGlassSwitch extends StatelessWidget {
  const LiquidGlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onChanged != null;
    return Semantics(
      button: true,
      toggled: value,
      enabled: enabled,
      label: 'Pengaturan ${value ? 'aktif' : 'nonaktif'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 56,
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: (value
                    ? (isDark ? const Color(0xFFEEEEEE) : const Color(0xFF202020))
                    : (isDark ? const Color(0xFF3B3B3B) : const Color(0xFFD9D9D9)))
                .withValues(alpha: enabled ? 0.78 : 0.42),
            border: Border.all(
              color: Colors.white.withValues(alpha: value ? 0.42 : 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.08),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Align(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: value
                      ? [
                          isDark ? Colors.black : Colors.white,
                          isDark ? const Color(0xFFBBBBBB) : const Color(0xFFE5E5E5),
                        ]
                      : [
                          isDark ? const Color(0xFFEEEEEE) : const Color(0xFF777777),
                          isDark ? const Color(0xFFAAAAAA) : const Color(0xFF444444),
                        ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// SwitchListTile replacement: text stays readable and the toggle is custom glass.
class GlassSwitchTile extends StatelessWidget {
  const GlassSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.contentPadding = const EdgeInsets.symmetric(vertical: 4),
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return InkWell(
      onTap: enabled ? () => onChanged!(!value) : null,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: contentPadding,
        child: Row(
          children: [
            Expanded(
              child: Opacity(
                opacity: enabled ? 1 : 0.52,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle(
                      style: Theme.of(context).textTheme.bodyLarge ??
                          const TextStyle(),
                      child: title,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      DefaultTextStyle(
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ) ??
                            const TextStyle(fontSize: 12),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            IgnorePointer(
              child: LiquidGlassSwitch(value: value, onChanged: onChanged),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular Liquid Glass keypad key. Equal dimensions and ClipOval keep it round.
class LiquidGlassKeypadButton extends StatelessWidget {
  const LiquidGlassKeypadButton({
    super.key,
    this.label,
    this.icon,
    required this.onTap,
    this.enabled = true,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = AppSettings.instance;
    return AspectRatio(
      aspectRatio: 1,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: settings.buttonGlassEnabled ? settings.buttonBlur : 0,
            sigmaY: settings.buttonGlassEnabled ? settings.buttonBlur : 0,
          ),
          child: Material(
            color: (isDark ? const Color(0xFF303030) : Colors.white).withValues(
              alpha: settings.buttonGlassEnabled ? 0.56 : 1,
            ),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: settings.buttonGlassEnabled
                          ? 0.30 + settings.buttonReflection * 0.24
                          : 0.10,
                    ),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(
                        alpha: settings.buttonGlassEnabled
                            ? 0.10 + settings.buttonReflection * 0.16
                            : 0.02,
                      ),
                      Colors.transparent,
                      (isDark ? Colors.black : Colors.white).withValues(
                        alpha: 0.12,
                      ),
                    ],
                  ),
                ),
                child: Center(
                  child: icon != null
                      ? Icon(
                          icon,
                          size: 23,
                          color: Theme.of(context).colorScheme.onSurface,
                        )
                      : Text(
                          label!,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lightweight painted highlights that mimic curved glass refraction.
class GlassRefractionPainter extends CustomPainter {
  const GlassRefractionPainter({required this.strength, required this.isDark});

  final double strength;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || strength <= 0) return;
    final normalized = strength.clamp(0.0, 1.0).toDouble();
    final alpha = normalized * 0.15;
    final color = (isDark ? Colors.white : Colors.black).withValues(alpha: alpha);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 + normalized * 0.8
      ..strokeCap = StrokeCap.round;

    final upperWave = Path()
      ..moveTo(-size.width * 0.08, size.height * 0.34)
      ..cubicTo(
        size.width * 0.24,
        size.height * (0.12 + normalized * 0.06),
        size.width * 0.46,
        size.height * (0.62 - normalized * 0.08),
        size.width * 1.08,
        size.height * 0.28,
      );
    final lowerWave = Path()
      ..moveTo(-size.width * 0.05, size.height * 0.82)
      ..cubicTo(
        size.width * 0.28,
        size.height * (0.58 + normalized * 0.05),
        size.width * 0.70,
        size.height * (1.02 - normalized * 0.12),
        size.width * 1.05,
        size.height * 0.68,
      );
    canvas.drawPath(upperWave, paint);
    canvas.drawPath(
      lowerWave,
      paint..color = color.withValues(alpha: alpha * 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant GlassRefractionPainter oldDelegate) =>
      oldDelegate.strength != strength || oldDelegate.isDark != isDark;
}

String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
