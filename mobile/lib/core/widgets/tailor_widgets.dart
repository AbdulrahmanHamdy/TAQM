import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Dashed running-stitch divider echoing a tailor's chalk & basting seam.
class StitchDivider extends StatelessWidget {
  final Color? color;
  final double height;
  final bool showCenterPin;

  const StitchDivider({
    super.key,
    this.color,
    this.height = 18,
    this.showCenterPin = false,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = color ?? Theme.of(context).colorScheme.outline;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _StitchPainter(
          color: lineColor,
          pinColor: Theme.of(context).colorScheme.tertiary,
          showCenterPin: showCenterPin,
        ),
      ),
    );
  }
}

class _StitchPainter extends CustomPainter {
  final Color color;
  final Color pinColor;
  final bool showCenterPin;

  _StitchPainter({
    required this.color,
    required this.pinColor,
    required this.showCenterPin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final y = size.height / 2;
    const dash = 7.0;
    const gap = 5.0;
    double x = 0;
    final centerX = size.width / 2;

    while (x < size.width) {
      if (showCenterPin && (x - centerX).abs() < 14) {
        x += dash + gap;
        continue;
      }
      final endX = math.min(x + dash, size.width);
      canvas.drawLine(Offset(x, y), Offset(endX, y), paint);
      x += dash + gap;
    }

    if (showCenterPin) {
      final pinPaint = Paint()..color = pinColor;
      canvas.drawCircle(Offset(centerX, y), 4.0, pinPaint);
      canvas.drawCircle(
        Offset(centerX, y),
        6.5,
        Paint()
          ..color = pinColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StitchPainter old) =>
      old.color != color || old.showCenterPin != showCenterPin;
}

/// Woven fabric-tag pill with a punched grommet eyelet.
class FabricTag extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? swatchColor;
  final VoidCallback? onTap;
  final bool selected;

  const FabricTag({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.swatchColor,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = selected
        ? cs.primary
        : (backgroundColor ?? cs.secondaryContainer.withValues(alpha: 0.72));
    final fg = selected ? cs.onPrimary : (textColor ?? cs.onSurface);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 12, 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? cs.primary : cs.outline.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: swatchColor ?? fg.withValues(alpha: 0.28),
                  border: Border.all(color: fg.withValues(alpha: 0.55), width: 1.2),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Drafting-paper pattern card with subtle corner ticks and optional stitch inset.
class PaperPatternCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showStitchBorder;
  final Color? color;

  const PaperPatternCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.showStitchBorder = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: color ?? cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline.withValues(alpha: 0.75)),
      ),
      child: CustomPaint(
        painter: showStitchBorder
            ? _DashedRectPainter(color: cs.outline.withValues(alpha: 0.65))
            : null,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  _DashedRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final inset = 6.0;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2),
      const Radius.circular(11),
    );
    final path = Path()..addRRect(rect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + 6, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter old) => old.color != color;
}

/// Compact 48px-readable TAQM stitched crest widget.
class TaqmBrandCrest extends StatelessWidget {
  final double size;
  final bool useFullCrest;

  const TaqmBrandCrest({
    super.key,
    this.size = 44,
    this.useFullCrest = false,
  });

  @override
  Widget build(BuildContext context) {
    if (useFullCrest) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          'assets/brand/taqm_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return SvgPicture.asset(
      'assets/brand/taqm_logo_mark.svg',
      width: size,
      height: size,
      semanticsLabel: 'TAQM logo',
    );
  }
}

/// Pendulum hanger swing feedback shown when hanging a piece or saving an outfit.
class HangerSaveDialog extends StatefulWidget {
  final String message;

  const HangerSaveDialog({super.key, required this.message});

  static Future<void> show(BuildContext context, String message) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => HangerSaveDialog(message: message),
    );
  }

  @override
  State<HangerSaveDialog> createState() => _HangerSaveDialogState();
}

class _HangerSaveDialogState extends State<HangerSaveDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final cs = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final angle = reduceMotion
                    ? 0.0
                    : math.sin(_controller.value * math.pi * 3) * 0.22 * (1 - _controller.value);
                return Transform.rotate(
                  alignment: Alignment.topCenter,
                  angle: angle,
                  child: child,
                );
              },
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.checkroom_rounded, size: 40, color: cs.primary),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyAtelierState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyAtelierState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: PaperPatternCard(
          showStitchBorder: true,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, size: 36, color: cs.primary),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
