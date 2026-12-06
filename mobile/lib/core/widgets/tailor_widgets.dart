import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';

/// Clean hairline editorial divider replacing heavy dashed borders.
class StitchDivider extends StatelessWidget {
  final Color? color;
  final double height;
  final bool showCenterPin;

  const StitchDivider({
    super.key,
    this.color,
    this.height = 20,
    this.showCenterPin = false,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = color ?? Theme.of(context).colorScheme.outlineVariant;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: Container(
          height: 1,
          width: double.infinity,
          color: lineColor.withValues(alpha: 0.8),
        ),
      ),
    );
  }
}

/// Minimal pill tag for categories, colors, and metadata.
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
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 14, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (swatchColor != null) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: swatchColor,
                    border: Border.all(
                      color: fg.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calm editorial card with soft surface contrast, hairline border, and optional gentle elevation.
class PaperPatternCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showStitchBorder;
  final Color? color;
  final VoidCallback? onTap;

  const PaperPatternCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.showStitchBorder = false,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = color ?? cs.surface;

    final inner = Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: showStitchBorder
              ? TaqmColors.softBlueAccent.withValues(alpha: 0.45)
              : cs.outlineVariant,
          width: 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: TaqmColors.charcoal.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (onTap == null) return inner;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: inner,
      ),
    );
  }
}

/// Official TAQM logo widget preserved cleanly across screens.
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
        borderRadius: BorderRadius.circular(size * 0.24),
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

/// Calm confirmation feedback dialog when saving a garment or outfit.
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

class _HangerSaveDialogState extends State<HangerSaveDialog> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: TaqmColors.sagePositive.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 32,
                color: TaqmColors.sagePositive,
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
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 30, color: cs.onSurface),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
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
