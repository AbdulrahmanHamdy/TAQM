import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';

enum GarmentCategory {
  tops(1),
  bottoms(2),
  outerwear(3),
  shoes(4),
  accessories(5),
  onePiece(6);

  final int apiValue;
  const GarmentCategory(this.apiValue);

  static GarmentCategory fromInt(int val) =>
      GarmentCategory.values.firstWhere((e) => e.apiValue == val, orElse: () => GarmentCategory.tops);

  static GarmentCategory fromApiString(String val) {
    switch (val.toLowerCase()) {
      case 'bottoms':
      case '2':
        return GarmentCategory.bottoms;
      case 'outerwear':
      case '3':
        return GarmentCategory.outerwear;
      case 'shoes':
      case '4':
        return GarmentCategory.shoes;
      case 'accessories':
      case '5':
        return GarmentCategory.accessories;
      case 'onepiece':
      case '6':
        return GarmentCategory.onePiece;
      default:
        return GarmentCategory.tops;
    }
  }

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        GarmentCategory.tops => l10n.catTops,
        GarmentCategory.bottoms => l10n.catBottoms,
        GarmentCategory.outerwear => l10n.catOuterwear,
        GarmentCategory.shoes => l10n.catShoes,
        GarmentCategory.accessories => l10n.catAccessories,
        GarmentCategory.onePiece => l10n.catOnePiece,
      };
}

class GarmentModel {
  final String id;
  final String name;
  final GarmentCategory category;
  final String subType;
  final String primaryColor;
  final String primaryColorHex;
  final List<String> secondaryColors;
  final String pattern;
  final List<String> seasons;
  final int formality;
  final List<String> styleTags;
  final String? localImagePath;
  final String remoteImageUrl;
  final String? thumbnailUrl;
  final double? purchasePrice;
  final String currency;
  final String? brand;
  final String? notes;
  final bool isFavorite;
  final int wearCount;
  final DateTime? lastWornAt;
  final String syncStatus; // synced | pending | deleted
  final DateTime createdAt;
  final DateTime updatedAt;

  const GarmentModel({
    required this.id,
    required this.name,
    required this.category,
    required this.subType,
    required this.primaryColor,
    required this.primaryColorHex,
    required this.secondaryColors,
    required this.pattern,
    required this.seasons,
    required this.formality,
    required this.styleTags,
    this.localImagePath,
    this.remoteImageUrl = '',
    this.thumbnailUrl,
    this.purchasePrice,
    this.currency = 'EGP',
    this.brand,
    this.notes,
    this.isFavorite = false,
    this.wearCount = 0,
    this.lastWornAt,
    this.syncStatus = 'pending',
    required this.createdAt,
    required this.updatedAt,
  });

  Color get colorValue {
    final clean = primaryColorHex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF2D5836);
  }

  Map<String, dynamic> toCreatePayload() => {
        'clientId': id,
        'name': name,
        'category': category.apiValue,
        'subType': subType,
        'primaryColor': primaryColor,
        'primaryColorHex': primaryColorHex,
        'secondaryColors': secondaryColors,
        'pattern': pattern,
        'seasons': seasons,
        'formality': formality,
        'styleTags': styleTags,
        'imageUrl': remoteImageUrl.isNotEmpty ? remoteImageUrl : '/uploads/local/$id.webp',
        'thumbnailUrl': thumbnailUrl,
        'purchasePrice': purchasePrice,
        'currency': currency,
        'brand': brand,
        'notes': notes,
        'isFavorite': isFavorite,
      };

  factory GarmentModel.fromApiJson(Map<String, dynamic> json) => GarmentModel(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        category: json['category'] is int
            ? GarmentCategory.fromInt(json['category'] as int)
            : GarmentCategory.fromApiString('${json['category']}'),
        subType: json['subType'] as String? ?? '',
        primaryColor: json['primaryColor'] as String? ?? '',
        primaryColorHex: json['primaryColorHex'] as String? ?? '#163621',
        secondaryColors: (json['secondaryColors'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        pattern: json['pattern'] as String? ?? 'Solid',
        seasons: (json['seasons'] as List<dynamic>? ?? ['AllSeason']).map((e) => '$e').toList(),
        formality: (json['formality'] as num?)?.toInt() ?? 3,
        styleTags: (json['styleTags'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        remoteImageUrl: json['imageUrl'] as String? ?? '',
        thumbnailUrl: json['thumbnailUrl'] as String?,
        purchasePrice: (json['purchasePrice'] as num?)?.toDouble(),
        currency: json['currency'] as String? ?? 'EGP',
        brand: json['brand'] as String?,
        notes: json['notes'] as String?,
        isFavorite: json['isFavorite'] as bool? ?? false,
        wearCount: (json['wearCount'] as num?)?.toInt() ?? 0,
        lastWornAt: json['lastWornAtUtc'] != null ? DateTime.tryParse('${json['lastWornAtUtc']}') : null,
        syncStatus: 'synced',
        createdAt: DateTime.tryParse('${json['createdAtUtc']}') ?? DateTime.now().toUtc(),
        updatedAt: DateTime.tryParse('${json['updatedAtUtc']}') ?? DateTime.now().toUtc(),
      );

  static List<String> decodeList(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => '$e').toList();
    } catch (_) {
      return const [];
    }
  }
}

class OutfitItemPlacement {
  final String id;
  final String garmentId;
  final int slotType; // 1=Top,2=Bottom,3=Outerwear,4=Shoes,5=Accessory,6=OnePiece
  final double positionX;
  final double positionY;
  final double scale;
  final double rotationDeg;
  final int zIndex;
  final GarmentModel? garment;

  const OutfitItemPlacement({
    required this.id,
    required this.garmentId,
    required this.slotType,
    required this.positionX,
    required this.positionY,
    this.scale = 1.0,
    this.rotationDeg = 0.0,
    this.zIndex = 0,
    this.garment,
  });

  OutfitItemPlacement copyWith({
    String? garmentId,
    double? positionX,
    double? positionY,
    double? scale,
    double? rotationDeg,
    int? zIndex,
    GarmentModel? garment,
  }) =>
      OutfitItemPlacement(
        id: id,
        garmentId: garmentId ?? this.garmentId,
        slotType: slotType,
        positionX: positionX ?? this.positionX,
        positionY: positionY ?? this.positionY,
        scale: scale ?? this.scale,
        rotationDeg: rotationDeg ?? this.rotationDeg,
        zIndex: zIndex ?? this.zIndex,
        garment: garment ?? this.garment,
      );

  Map<String, dynamic> toApiJson() => {
        'garmentId': garmentId,
        'slotType': slotType,
        'positionX': positionX,
        'positionY': positionY,
        'scale': scale,
        'rotationDeg': rotationDeg,
        'zIndex': zIndex,
      };
}

class OutfitModel {
  final String id;
  final String name;
  final String? occasion;
  final String? reason;
  final String? weatherSummary;
  final bool isAiGenerated;
  final bool isFavorite;
  final String? plannedDate; // YYYY-MM-DD
  final List<OutfitItemPlacement> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OutfitModel({
    required this.id,
    required this.name,
    this.occasion,
    this.reason,
    this.weatherSummary,
    this.isAiGenerated = false,
    this.isFavorite = false,
    this.plannedDate,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toSavePayload() => {
        'clientId': id,
        'name': name,
        'occasion': occasion,
        'reason': reason,
        'weatherSummary': weatherSummary,
        'isAiGenerated': isAiGenerated,
        'isFavorite': isFavorite,
        'plannedDate': plannedDate,
        'items': items.map((i) => i.toApiJson()).toList(),
      };
}

class WearLogModel {
  final String id;
  final String? outfitId;
  final String? garmentId;
  final String? outfitName;
  final String? garmentName;
  final String wornDate; // YYYY-MM-DD
  final String? notes;
  final double? weatherTempC;
  final String? weatherCondition;
  final DateTime createdAt;

  const WearLogModel({
    required this.id,
    this.outfitId,
    this.garmentId,
    this.outfitName,
    this.garmentName,
    required this.wornDate,
    this.notes,
    this.weatherTempC,
    this.weatherCondition,
    required this.createdAt,
  });
}

class GarmentAnalysisResult {
  final GarmentCategory category;
  final String subType;
  final String primaryColor;
  final String primaryColorHex;
  final List<String> secondaryColors;
  final String pattern;
  final List<String> seasons;
  final int formality;
  final List<String> styleTags;
  final bool fromCache;

  const GarmentAnalysisResult({
    required this.category,
    required this.subType,
    required this.primaryColor,
    required this.primaryColorHex,
    required this.secondaryColors,
    required this.pattern,
    required this.seasons,
    required this.formality,
    required this.styleTags,
    this.fromCache = false,
  });

  factory GarmentAnalysisResult.fromJson(Map<String, dynamic> json) => GarmentAnalysisResult(
        category: GarmentCategory.fromApiString('${json['category']}'),
        subType: json['subType'] as String? ?? 'Shirt',
        primaryColor: json['primaryColor'] as String? ?? 'Green',
        primaryColorHex: json['primaryColorHex'] as String? ?? '#163621',
        secondaryColors: (json['secondaryColors'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        pattern: json['pattern'] as String? ?? 'Solid',
        seasons: (json['seasons'] as List<dynamic>? ?? ['AllSeason']).map((e) => '$e').toList(),
        formality: (json['formality'] as num?)?.toInt() ?? 3,
        styleTags: (json['styleTags'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        fromCache: json['fromCache'] as bool? ?? false,
      );
}
