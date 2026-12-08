import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

enum OutfitVisualFilter {
  studioCrisp,
  warmEditorial,
  coolClean,
  highContrast,
  natural;

  ColorFilter? get colorFilter => switch (this) {
        OutfitVisualFilter.natural => null,
        OutfitVisualFilter.studioCrisp => const ColorFilter.matrix(<double>[
            1.07, 0, 0, 0, 4,
            0, 1.07, 0, 0, 4,
            0, 0, 1.07, 0, 5,
            0, 0, 0, 1, 0,
          ]),
        OutfitVisualFilter.warmEditorial => const ColorFilter.matrix(<double>[
            1.08, 0.02, 0, 0, 6,
            0.01, 1.04, 0, 0, 3,
            0, 0, 0.94, 0, -2,
            0, 0, 0, 1, 0,
          ]),
        OutfitVisualFilter.coolClean => const ColorFilter.matrix(<double>[
            0.96, 0, 0.02, 0, 2,
            0, 1.03, 0.02, 0, 3,
            0.02, 0.02, 1.09, 0, 6,
            0, 0, 0, 1, 0,
          ]),
        OutfitVisualFilter.highContrast => const ColorFilter.matrix(<double>[
            1.16, 0, 0, 0, -8,
            0, 1.16, 0, 0, -8,
            0, 0, 1.16, 0, -8,
            0, 0, 0, 1, 0,
          ]),
      };
}

enum OutfitStudioBackdrop {
  studioWall,
  warmCream,
  pureWhite,
}

/// Computes cohesive, editorial outfit coordinates modeled after studio lookboards:
/// Tops/Outerwear sit neatly at top, trousers align beneath, shoes rest cleanly on the
/// studio floor below trouser hems, and accessories nestle on the right column.
class FlatLayLayoutCalculator {
  static List<OutfitItemPlacement> arrange(List<GarmentModel> garments) {
    if (garments.isEmpty) return const [];
    final items = <OutfitItemPlacement>[];

    final tops = garments.where((g) => g.category == GarmentCategory.tops).toList();
    final outerwear = garments.where((g) => g.category == GarmentCategory.outerwear).toList();
    final onePieces = garments.where((g) => g.category == GarmentCategory.onePiece).toList();
    final bottoms = garments.where((g) => g.category == GarmentCategory.bottoms).toList();
    final shoes = garments.where((g) => g.category == GarmentCategory.shoes).toList();
    final accessories = garments.where((g) => g.category == GarmentCategory.accessories).toList();

    final hasOuter = outerwear.isNotEmpty;
    final hasAcc = accessories.isNotEmpty;

    // Bottoms centered nicely beneath the upper layer
    for (var i = 0; i < bottoms.length; i++) {
      final g = bottoms[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.16 : 0.24,
        positionY: hasOuter ? 0.37 + (i * 0.03) : 0.33 + (i * 0.03),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 1 + i,
        garment: g,
      ));
    }

    // One-piece centered cleanly above shoes
    for (var i = 0; i < onePieces.length; i++) {
      final g = onePieces[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.14 : 0.20,
        positionY: 0.04 + (i * 0.03),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 2 + i,
        garment: g,
      ));
    }

    // Top: centered if solo, or right-of-outerwear side-by-side when paired with jacket/blazer
    for (var i = 0; i < tops.length; i++) {
      final g = tops[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasOuter ? 0.46 : (hasAcc ? 0.14 : 0.21),
        positionY: 0.03 + (i * 0.03),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 3 + i,
        garment: g,
      ));
    }

    // Outerwear: upper-left beside the shirt/top (matches lookbook composition)
    for (var i = 0; i < outerwear.length; i++) {
      final g = outerwear[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: tops.isNotEmpty ? 0.06 : (hasAcc ? 0.14 : 0.21),
        positionY: 0.03 + (i * 0.03),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 4 + i,
        garment: g,
      ));
    }

    // Shoes resting naturally below the trouser hem on the studio floor
    for (var i = 0; i < shoes.length; i++) {
      final g = shoes[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: (hasAcc ? 0.22 : 0.30) + (i * 0.06),
        positionY: 0.74,
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 5 + i,
        garment: g,
      ));
    }

    // Accessories (watch, belt, bag) showcased cleanly along the right column
    for (var i = 0; i < accessories.length; i++) {
      final g = accessories[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: 0.65,
        positionY: (0.35 + i * 0.18).clamp(0.18, 0.68),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 7 + i,
        garment: g,
      ));
    }

    return items;
  }

  /// Recalculates normalized coordinates for existing placements (e.g. after swapping a garment).
  static List<OutfitItemPlacement> recalculatePlacements(List<OutfitItemPlacement> current) {
    final garments = current.map((p) => p.garment).whereType<GarmentModel>().toList();
    if (garments.isEmpty) return current;
    final fresh = arrange(garments);
    final byGarmentId = {for (final f in fresh) f.garmentId: f};

    return current.map((existing) {
      final recalculated = byGarmentId[existing.garmentId];
      if (recalculated == null) return existing;
      return existing.copyWith(
        positionX: recalculated.positionX,
        positionY: recalculated.positionY,
        scale: recalculated.scale,
        rotationDeg: recalculated.rotationDeg,
        zIndex: recalculated.zIndex,
      );
    }).toList();
  }
}

/// Editorial lookbook outfit composition rendered 100% locally in Flutter using
/// background-removed PNG cutouts, unified Flutter ColorFilters, studio wall/floor
/// lighting, and soft contact shadows. Zero AI image generation costs.
class FlatLayOutfitView extends StatelessWidget {
  final List<OutfitItemPlacement> items;
  final String? selectedItemId;
  final bool interactive;
  final bool showColorComboPill;
  final double height;
  final OutfitVisualFilter visualFilter;
  final OutfitStudioBackdrop backdrop;
  final ValueChanged<OutfitItemPlacement>? onSelectItem;
  final ValueChanged<OutfitItemPlacement>? onDoubleTapItem;
  final void Function(OutfitItemPlacement item, Offset deltaNorm)? onDragItem;

  const FlatLayOutfitView({
    super.key,
    required this.items,
    this.selectedItemId,
    this.interactive = false,
    this.showColorComboPill = true,
    this.height = 360,
    this.visualFilter = OutfitVisualFilter.studioCrisp,
    this.backdrop = OutfitStudioBackdrop.studioWall,
    this.onSelectItem,
    this.onDoubleTapItem,
    this.onDragItem,
  });

  (double wFrac, double hFrac) _fractionsForSlot(int slotType, bool hasOuter) => switch (slotType) {
        3 => (hasOuter ? 0.45 : 0.56, 0.36), // Outerwear
        6 => (0.58, 0.67), // OnePiece
        2 => (0.50, 0.44), // Bottoms
        4 => (0.38, 0.23), // Shoes
        5 => (0.28, 0.24), // Accessories
        _ => (hasOuter ? 0.45 : 0.58, 0.35), // Tops
      };

  bool _hasRealPhoto(GarmentModel g) {
    if (g.preferredRemoteImageUrl.isNotEmpty &&
        !g.preferredRemoteImageUrl.startsWith('/uploads/local/')) {
      return true;
    }
    return g.localImagePath != null &&
        g.localImagePath!.isNotEmpty &&
        File(g.localImagePath!).existsSync();
  }

  String _colorComboLabel(List<OutfitItemPlacement> sorted) {
    final ordered = List<OutfitItemPlacement>.from(sorted)
      ..sort((a, b) {
        int rank(int slot) => switch (slot) {
              1 => 0,
              6 => 1,
              3 => 2,
              2 => 3,
              4 => 4,
              _ => 5,
            };
        return rank(a.slotType).compareTo(rank(b.slotType));
      });

    final names = <String>[];
    for (final p in ordered) {
      final c = p.garment?.primaryColor.trim() ?? '';
      if (c.isEmpty) continue;
      if (!names.any((e) => e.toLowerCase() == c.toLowerCase())) {
        names.add(c);
      }
      if (names.length == 2) break;
    }
    return names.join(' + ');
  }

  Color _pillBackgroundColor(List<OutfitItemPlacement> sorted) {
    for (final slot in [2, 3, 1, 6]) {
      final found = sorted.where((p) => p.slotType == slot && p.garment != null).firstOrNull;
      if (found != null) {
        final hex = found.garment!.primaryColorHex.replaceFirst('#', '');
        if (hex.length == 6) {
          final parsed = Color(int.tryParse('FF$hex', radix: 16) ?? 0xFF30343B);
          final hsl = HSLColor.fromColor(parsed);
          return hsl.withLightness(hsl.lightness.clamp(0.18, 0.34)).toColor();
        }
      }
    }
    return TaqmColors.charcoal;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderCol = isDark ? const Color(0xFF2B313C) : const Color(0xFFDAD6CE);

    final sorted = List<OutfitItemPlacement>.from(items)
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    final hasOuter = sorted.any((i) => i.slotType == GarmentCategory.outerwear.apiValue);
    final hasShoes = sorted.any((i) => i.slotType == GarmentCategory.shoes.apiValue);
    final comboLabel = showColorComboPill ? _colorComboLabel(sorted) : '';
    final pillColor = _pillBackgroundColor(sorted);

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderCol, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final artH = comboLabel.isNotEmpty ? (h - 42).clamp(140.0, h) : h;

          return ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _StudioBackdropLayer(
                    backdrop: backdrop,
                    isDark: isDark,
                    showFloorShadow: hasShoes,
                  ),
                ),
                for (final item in sorted)
                  if (item.garment != null) _buildPiece(context, item, w, artH, hasOuter),
                if (comboLabel.isNotEmpty)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 8,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          comboLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPiece(
    BuildContext context,
    OutfitItemPlacement item,
    double w,
    double h,
    bool hasOuter,
  ) {
    final g = item.garment!;
    final (wFrac, hFrac) = _fractionsForSlot(item.slotType, hasOuter);
    final pieceW = w * wFrac;
    final pieceH = h * hFrac;
    final isSelected = selectedItemId == item.id;

    final left = (item.positionX * w).clamp(4.0, math.max(4.0, w - pieceW * 0.72)).toDouble();
    final top = (item.positionY * h).clamp(4.0, math.max(4.0, h - pieceH * 0.72)).toDouble();

    Widget baseImage = GarmentImage(
      garment: g,
      fit: BoxFit.contain,
      preferFullResolution: interactive || height >= 330,
    );

    final activeFilter = visualFilter.colorFilter;
    if (activeFilter != null) {
      baseImage = ColorFiltered(colorFilter: activeFilter, child: baseImage);
    }

    final withContactShadow = _hasRealPhoto(g)
        ? Stack(
            fit: StackFit.expand,
            children: [
              Transform.translate(
                offset: const Offset(2.0, 6.0),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.16),
                      BlendMode.srcIn,
                    ),
                    child: baseImage,
                  ),
                ),
              ),
              baseImage,
            ],
          )
        : baseImage;

    Widget pieceWidget = Transform.rotate(
      angle: item.rotationDeg * math.pi / 180,
      child: Transform.scale(
        scale: item.scale,
        child: Container(
          width: pieceW,
          height: pieceH,
          decoration: isSelected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: TaqmColors.softBlueAccent, width: 1.8),
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.30),
                )
              : null,
          child: withContactShadow,
        ),
      ),
    );

    if (!interactive) {
      if (onSelectItem != null) {
        pieceWidget = GestureDetector(
          onTap: () => onSelectItem!(item),
          child: pieceWidget,
        );
      }
      return AnimatedPositioned(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        left: left,
        top: top,
        child: pieceWidget,
      );
    }

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 120),
      left: left,
      top: top,
      child: GestureDetector(
        onTap: () => onSelectItem?.call(item),
        onDoubleTap: () => onDoubleTapItem?.call(item),
        onPanUpdate: (details) {
          onDragItem?.call(
            item,
            Offset(details.delta.dx / w, details.delta.dy / h),
          );
        },
        child: pieceWidget,
      ),
    );
  }
}

class _StudioBackdropLayer extends StatelessWidget {
  final OutfitStudioBackdrop backdrop;
  final bool isDark;
  final bool showFloorShadow;

  const _StudioBackdropLayer({
    required this.backdrop,
    required this.isDark,
    required this.showFloorShadow,
  });

  @override
  Widget build(BuildContext context) {
    if (backdrop == OutfitStudioBackdrop.pureWhite && !isDark) {
      return const ColoredBox(color: Colors.white);
    }
    if (backdrop == OutfitStudioBackdrop.warmCream && !isDark) {
      return const ColoredBox(color: Color(0xFFF5F4F0));
    }

    final wallTop = isDark ? const Color(0xFF20242C) : const Color(0xFFE4E0D8);
    final wallBottom = isDark ? const Color(0xFF1A1E25) : const Color(0xFFD6D1C8);
    final floorColor = isDark ? const Color(0xFF15181E) : const Color(0xFFC5BEB2);

    return CustomPaint(
      painter: _EditorialStudioPainter(
        wallTop: wallTop,
        wallBottom: wallBottom,
        floorColor: floorColor,
        showFloorShadow: showFloorShadow,
      ),
    );
  }
}

class _EditorialStudioPainter extends CustomPainter {
  final Color wallTop;
  final Color wallBottom;
  final Color floorColor;
  final bool showFloorShadow;

  const _EditorialStudioPainter({
    required this.wallTop,
    required this.wallBottom,
    required this.floorColor,
    required this.showFloorShadow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height * 0.79;

    final wallRect = Rect.fromLTWH(0, 0, size.width, horizonY);
    final wallPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, horizonY * 0.42),
        size.width * 0.85,
        [wallTop, wallBottom],
      );
    canvas.drawRect(wallRect, wallPaint);

    final floorRect = Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY);
    final floorPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, horizonY),
        Offset(0, size.height),
        [floorColor, floorColor.withValues(alpha: 0.92)],
      );
    canvas.drawRect(floorRect, floorPaint);

    // Subtle studio wall-floor horizon blend
    final horizonLine = Paint()
      ..color = Colors.black.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, horizonY), Offset(size.width, horizonY), horizonLine);

    if (showFloorShadow) {
      final shadowRect = Rect.fromCenter(
        center: Offset(size.width * 0.50, size.height * 0.855),
        width: size.width * 0.42,
        height: 18,
      );
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
      canvas.drawOval(shadowRect, shadowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialStudioPainter oldDelegate) =>
      oldDelegate.wallTop != wallTop ||
      oldDelegate.floorColor != floorColor ||
      oldDelegate.showFloorShadow != showFloorShadow;
}
