import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

/// Computes balanced, mannequin-free editorial flat-lay coordinates for an outfit's
/// actual clothing pieces, adapting to whichever categories are present.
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

    for (var i = 0; i < tops.length; i++) {
      final g = tops[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasOuter ? 0.24 : (hasAcc ? 0.34 : 0.36),
        positionY: 0.06 + (i * 0.04),
        scale: 1.0,
        rotationDeg: hasOuter ? -2.0 : 0.0,
        zIndex: 2 + i,
        garment: g,
      ));
    }

    for (var i = 0; i < outerwear.length; i++) {
      final g = outerwear[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: tops.isNotEmpty ? 0.56 : 0.36,
        positionY: 0.07 + (i * 0.04),
        scale: 1.05,
        rotationDeg: tops.isNotEmpty ? 2.5 : 0.0,
        zIndex: 4 + i,
        garment: g,
      ));
    }

    for (var i = 0; i < onePieces.length; i++) {
      final g = onePieces[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.30 : 0.35,
        positionY: 0.10 + (i * 0.05),
        scale: 1.25,
        rotationDeg: 0.0,
        zIndex: 3 + i,
        garment: g,
      ));
    }

    for (var i = 0; i < bottoms.length; i++) {
      final g = bottoms[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.32 : 0.36,
        positionY: 0.40 + (i * 0.04),
        scale: 1.08,
        rotationDeg: 0.0,
        zIndex: 1 + i,
        garment: g,
      ));
    }

    for (var i = 0; i < shoes.length; i++) {
      final g = shoes[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: hasAcc ? 0.33 + (i * 0.06) : 0.38 + (i * 0.06),
        positionY: 0.72,
        scale: 0.88,
        rotationDeg: -3.0,
        zIndex: 6 + i,
        garment: g,
      ));
    }

    for (var i = 0; i < accessories.length; i++) {
      final g = accessories[i];
      items.add(OutfitItemPlacement(
        id: '${g.id}_flat',
        garmentId: g.id,
        slotType: g.category.apiValue,
        positionX: 0.68,
        positionY: (0.42 + i * 0.20).clamp(0.18, 0.74),
        scale: 0.80,
        rotationDeg: i.isEven ? 3.0 : -3.0,
        zIndex: 8 + i,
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

/// Editorial flat-lay outfit visualization using transparent processed clothing PNGs
/// arranged naturally on a matte surface — strictly without any bodies or mannequins.
class FlatLayOutfitView extends StatelessWidget {
  final List<OutfitItemPlacement> items;
  final String? selectedItemId;
  final bool interactive;
  final double height;
  final ValueChanged<OutfitItemPlacement>? onSelectItem;
  final ValueChanged<OutfitItemPlacement>? onDoubleTapItem;
  final void Function(OutfitItemPlacement item, Offset deltaNorm)? onDragItem;

  const FlatLayOutfitView({
    super.key,
    required this.items,
    this.selectedItemId,
    this.interactive = false,
    this.height = 360,
    this.onSelectItem,
    this.onDoubleTapItem,
    this.onDragItem,
  });

  double _baseWidthForSlot(int slotType) => switch (slotType) {
        3 => 134, // Outerwear
        6 => 146, // OnePiece
        2 => 128, // Bottom
        4 => 104, // Shoes
        5 => 88, // Accessory
        _ => 124, // Top
      };

  double _baseHeightForSlot(int slotType) => switch (slotType) {
        6 => 176, // OnePiece
        2 => 144, // Bottom
        3 => 136, // Outerwear
        4 => 92, // Shoes
        5 => 88, // Accessory
        _ => 126, // Top
      };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg = isDark ? TaqmColors.nightStone : TaqmColors.warmOffWhite;
    final borderCol = Theme.of(context).colorScheme.outlineVariant;

    final sorted = List<OutfitItemPlacement>.from(items)
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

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

          return ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                for (final item in sorted)
                  if (item.garment != null)
                    _buildPiece(context, item, w, h),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPiece(BuildContext context, OutfitItemPlacement item, double w, double h) {
    final g = item.garment!;
    final baseW = _baseWidthForSlot(item.slotType) * (interactive ? 1.0 : 0.86);
    final baseH = _baseHeightForSlot(item.slotType) * (interactive ? 1.0 : 0.86);
    final isSelected = selectedItemId == item.id;

    final left = (item.positionX * w).clamp(6.0, math.max(6.0, w - baseW * 0.85)).toDouble();
    final top = (item.positionY * h).clamp(6.0, math.max(6.0, h - baseH * 0.85)).toDouble();

    Widget pieceWidget = Transform.rotate(
      angle: item.rotationDeg * math.pi / 180,
      child: Transform.scale(
        scale: item.scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: baseW,
          height: baseH,
          decoration: isSelected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: TaqmColors.softBlueAccent, width: 1.8),
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.45),
                )
              : null,
          padding: const EdgeInsets.all(4),
          child: GarmentImage(
            garment: g,
            fit: BoxFit.contain,
            preferFullResolution: interactive,
          ),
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
      duration: const Duration(milliseconds: 140),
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
