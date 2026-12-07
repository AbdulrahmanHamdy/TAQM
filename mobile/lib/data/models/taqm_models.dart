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
  final String? originalImagePath;
  final String remoteImageUrl;
  final String? originalImageUrl;
  final String? processedImageUrl;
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
    this.originalImagePath,
    this.remoteImageUrl = '',
    this.originalImageUrl,
    this.processedImageUrl,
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

  String get preferredRemoteImageUrl {
    if (processedImageUrl != null && processedImageUrl!.isNotEmpty) return processedImageUrl!;
    if (remoteImageUrl.isNotEmpty) return remoteImageUrl;
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) return thumbnailUrl!;
    return originalImageUrl ?? '';
  }

  String get preferredThumbUrl {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) return thumbnailUrl!;
    return preferredRemoteImageUrl;
  }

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
        'imageUrl': preferredRemoteImageUrl.isNotEmpty ? preferredRemoteImageUrl : '/uploads/local/$id.png',
        'thumbnailUrl': thumbnailUrl,
        'originalImageUrl': originalImageUrl,
        'processedImageUrl': processedImageUrl ?? (remoteImageUrl.isNotEmpty ? remoteImageUrl : null),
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
        originalImageUrl: json['originalImageUrl'] as String?,
        processedImageUrl: json['processedImageUrl'] as String?,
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

class FitCheckIssue {
  final String itemOrArea;
  final String issue;
  final String whyChangingHelps;
  final String practicalAlternative;

  const FitCheckIssue({
    required this.itemOrArea,
    required this.issue,
    required this.whyChangingHelps,
    required this.practicalAlternative,
  });

  factory FitCheckIssue.fromJson(Map<String, dynamic> json) => FitCheckIssue(
        itemOrArea: json['itemOrArea'] as String? ?? '',
        issue: json['issue'] as String? ?? '',
        whyChangingHelps: json['whyChangingHelps'] as String? ?? '',
        practicalAlternative: json['practicalAlternative'] as String? ?? '',
      );
}

class FitCheckAnalysisResult {
  final String verdict; // LookingGood | CouldBeBetter
  final String headline;
  final int coordinationScore;
  final String explanation;
  final List<String> strongestElements;
  final List<FitCheckIssue> improvements;
  final List<String> stylingTips;
  final List<String> detectedItems;
  final int remainingDailyQuota;

  const FitCheckAnalysisResult({
    required this.verdict,
    required this.headline,
    required this.coordinationScore,
    required this.explanation,
    required this.strongestElements,
    required this.improvements,
    required this.stylingTips,
    required this.detectedItems,
    required this.remainingDailyQuota,
  });

  bool get isLookingGood => verdict == 'LookingGood';

  factory FitCheckAnalysisResult.fromJson(Map<String, dynamic> json) => FitCheckAnalysisResult(
        verdict: json['verdict'] as String? ?? 'CouldBeBetter',
        headline: json['headline'] as String? ?? '',
        coordinationScore: (json['coordinationScore'] as num?)?.toInt() ?? 7,
        explanation: json['explanation'] as String? ?? '',
        strongestElements: (json['strongestElements'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        improvements: (json['improvements'] as List<dynamic>? ?? [])
            .map((e) => FitCheckIssue.fromJson(e as Map<String, dynamic>))
            .toList(),
        stylingTips: (json['stylingTips'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        detectedItems: (json['detectedItems'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        remainingDailyQuota: (json['remainingDailyQuota'] as num?)?.toInt() ?? 0,
      );
}

class WardrobeReplacementSuggestion {
  final String garmentId;
  final String replacesItem;
  final String category;
  final String reason;
  final GarmentModel garment;

  const WardrobeReplacementSuggestion({
    required this.garmentId,
    required this.replacesItem,
    required this.category,
    required this.reason,
    required this.garment,
  });

  factory WardrobeReplacementSuggestion.fromJson(Map<String, dynamic> json) =>
      WardrobeReplacementSuggestion(
        garmentId: '${json['garmentId']}',
        replacesItem: json['replacesItem'] as String? ?? '',
        category: json['category'] as String? ?? '',
        reason: json['reason'] as String? ?? '',
        garment: GarmentModel.fromApiJson(json['garment'] as Map<String, dynamic>),
      );
}

class ImproveOutfitResult {
  final String summary;
  final bool hasSuitableReplacements;
  final String? noReplacementReason;
  final List<WardrobeReplacementSuggestion> replacements;
  final List<String> improvedOutfitItemIds;
  final int remainingDailyQuota;

  const ImproveOutfitResult({
    required this.summary,
    required this.hasSuitableReplacements,
    this.noReplacementReason,
    required this.replacements,
    required this.improvedOutfitItemIds,
    required this.remainingDailyQuota,
  });

  factory ImproveOutfitResult.fromJson(Map<String, dynamic> json) => ImproveOutfitResult(
        summary: json['summary'] as String? ?? '',
        hasSuitableReplacements: json['hasSuitableReplacements'] as bool? ?? false,
        noReplacementReason: json['noReplacementReason'] as String?,
        replacements: (json['replacements'] as List<dynamic>? ?? [])
            .map((e) => WardrobeReplacementSuggestion.fromJson(e as Map<String, dynamic>))
            .toList(),
        improvedOutfitItemIds:
            (json['improvedOutfitItemIds'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        remainingDailyQuota: (json['remainingDailyQuota'] as num?)?.toInt() ?? 0,
      );
}

class StudioPhotoModel {
  final String id;
  final String itemType;
  final String originalPath;
  final String studioPngPath;
  final String dominantColorHex;
  final String dominantColorName;
  final bool backgroundRemoved;
  final String enhancementMethod;
  final String? garmentId;
  final DateTime createdAt;

  const StudioPhotoModel({
    required this.id,
    required this.itemType,
    required this.originalPath,
    required this.studioPngPath,
    required this.dominantColorHex,
    required this.dominantColorName,
    required this.backgroundRemoved,
    required this.enhancementMethod,
    this.garmentId,
    required this.createdAt,
  });
}
