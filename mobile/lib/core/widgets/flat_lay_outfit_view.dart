import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

/// Computes balanced, editorial flat-lay coordinates modeled after studio lookbooks:
/// Top overlaps trouser waistband cleanly, shoes nestle at lower-left shin/ankle,
/// outerwear layers beside/over the top, and accessories tuck neatly along the side.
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

    // Bottoms rendered below upper garments (zIndex 1)
    for (var i = 0; i < bottoms.length; i++) {
      final g = bottoms[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasOuter ? 0.22 : 0.24,
        positionY: 0.30 + (i * 0.03),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 1 + i,
        garment: g,
      ));
    }

    // One-piece centered cleanly
    for (var i = 0; i < onePieces.length; i++) {
      final g = onePieces[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.16 : 0.20,
        positionY: 0.05 + (i * 0.04),
        scale: 1.0,
        rotationDeg: 0.0,
        zIndex: 2 + i,
        garment: g,
      ));
    }

    // Top centered near upper-center so its hem overlaps the trouser waistband naturally
    for (var i = 0; i < tops.length; i++) {
      final g = tops[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasOuter ? 0.09 : 0.18,
        positionY: 0.04 + (i * 0.03),
        scale: 1.0,
        rotationDeg: hasOuter ? -1.5 : 0.0,
        zIndex: 3 + i,
        garment: g,
      ));
    }

    // Outerwear layered gracefully on the right shoulder / beside the top
    for (var i = 0; i < outerwear.length; i++) {
      final g = outerwear[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: tops.isNotEmpty ? 0.31 : 0.19,
        positionY: 0.05 + (i * 0.03),
        scale: 1.0,
        rotationDeg: tops.isNotEmpty ? 2.5 : 0.0,
        zIndex: 4 + i,
        garment: g,
      ));
    }

    // Shoes nestled cleanly at the lower-left side overlapping the lower trouser leg
    for (var i = 0; i < shoes.length; i++) {
      final g = shoes[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: 0.13 + (i * 0.08),
        positionY: 0.56,
        scale: 1.0,
        rotationDeg: -4.0,
        zIndex: 5 + i,
        garment: g,
      ));
    }

    // Accessories tucked neatly along the right side without crowding the core outfit
    for (var i = 0; i < accessories.length; i++) {
      final g = accessories[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: 0.67,
        positionY: (0.36 + i * 0.19).clamp(0.18, 0.68),
        scale: 1.0,
        rotationDeg: i.isEven ? 3.0 : -3.0,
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

/// Editorial lookbook flat-lay composition: transparent garments layered with natural
/// contour contact shadows, studio proportions, and a bottom color-combo pill ("Cream + Navy").
/// Zero bodies, mannequins, or silhouettes.
class FlatLayOutfitView extends StatelessWidget {
  final List<OutfitItemPlacement> items;
  final String? selectedItemId;
  final bool interactive;
  final bool showColorComboPill;
  final double height;
  final ValueChanged<OutfitItemPlacement>? onSelectItem;
  final ValueChanged<OutfitItemPlacement>? onDoubleTapItem;
  final void Function(OutfitItemPlacement item, Offset deltaNorm)? onDragItem;

  const FlatLayOutfitView({
    super.key,
    required this.items,
    this.selectedItemId,
    this.interactive = false,
    this.showColorComboPill = true,
    this.height = 320,
    this.onSelectItem,
    this.onDoubleTapItem,
    this.onDragItem,
  });

  (double wFrac, double hFrac) _fractionsForSlot(int slotType) => switch (slotType) {
        3 => (0.62, 0.45), // Outerwear
        6 => (0.60, 0.66), // OnePiece
        2 => (0.54, 0.54), // Bottoms
        4 => (0.34, 0.28), // Shoes
        5 => (0.24, 0.20), // Accessories
        _ => (0.64, 0.43), // Tops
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
    // Prefer Top / Outerwear + Bottom (up to 2-3 clean color names)
    final ordered = List<OutfitItemPlacement>.from(sorted)
      ..sort((a, b) {
        int rank(int slot) => switch (slot) {
              1 => 0, // Top
              6 => 0, // OnePiece
              3 => 1, // Outerwear
              2 => 2, // Bottom
              4 => 3, // Shoes
              _ => 4,
            };
        return rank(a.slotType).compareTo(rank(b.slotType));
      });

    final names = <String>[];
    for (final item in ordered) {
      final c = item.garment?.primaryColor.trim() ?? '';
      if (c.isNotEmpty && !names.any((n) => n.toLowerCase() == c.toLowerCase())) {
        names.add(c);
        if (names.length == 2) break;
      }
    }
    return names.join(' + ');
  }

  Color _pillBackgroundColor(List<OutfitItemPlacement> sorted) {
    final anchor = sorted
            .where((i) => i.slotType == 2 || i.slotType == 3 || i.slotType == 6)
            .map((i) => i.garment)
            .whereType<GarmentModel>()
            .firstOrNull ??
        sorted.map((i) => i.garment).whereType<GarmentModel>().firstOrNull;
    if (anchor == null) return const Color(0xFF232B3A);
    return Color.lerp(anchor.colorValue, const Color(0xFF181E29), 0.52)!;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg = isDark ? TaqmColors.nightStone : const Color(0xFFF6F2E9);
    final borderCol = Theme.of(context).colorScheme.outlineVariant;

    final sorted = List<OutfitItemPlacement>.from(items)
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    final comboLabel = showColorComboPill ? _colorComboLabel(sorted) : '';
    final pillColor = _pillBackgroundColor(sorted);

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderCol, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final artH = comboLabel.isNotEmpty ? (h - 46).clamp(120.0, h) : h;

          return ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                for (final item in sorted)
                  if (item.garment != null) _buildPiece(context, item, w, artH),
                if (comboLabel.isNotEmpty)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 10,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.10),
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

  Widget _buildPiece(BuildContext context, OutfitItemPlacement item, double w, double h) {
    final g = item.garment!;
    final (wFrac, hFrac) = _fractionsForSlot(item.slotType);
    final pieceW = w * wFrac;
    final pieceH = h * hFrac;
    final isSelected = selectedItemId == item.id;

    final left = (item.positionX * w).clamp(4.0, math.max(4.0, w - pieceW * 0.72)).toDouble();
    final top = (item.positionY * h).clamp(4.0, math.max(4.0, h - pieceH * 0.72)).toDouble();

    final baseImage = GarmentImage(
      garment: g,
      fit: BoxFit.contain,
      preferFullResolution: interactive,
    );

    final withContactShadow = _hasRealPhoto(g)
        ? Stack(
            fit: StackFit.expand,
            children: [
              Transform.translate(
                offset: const Offset(1.5, 4.5),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.14),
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
