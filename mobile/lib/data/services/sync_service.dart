import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taqm_mobile/data/local/app_database.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/data/remote/api_client.dart';

class SyncService {
  final AppDatabase db;
  final TaqmApiClient api;
  final TokenStorage tokens;
  static const _lastSyncKey = 'taqm_last_synced_at_utc';
  Future<int>? _inFlightSync;

  SyncService({
    required this.db,
    required this.api,
    required this.tokens,
  });

  Future<bool> isOnline() async {
    try {
      final results = await Connectivity().checkConnectivity().timeout(const Duration(seconds: 2));
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<int> syncNow() {
    final existing = _inFlightSync;
    if (existing != null) return existing;
    final run = _syncNowInternal().whenComplete(() {
      _inFlightSync = null;
    });
    _inFlightSync = run;
    return run;
  }

  Future<int> _syncNowInternal() async {
    final accessToken = await tokens.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) return 0;
    if (!await isOnline()) return 0;

    final pending = await db.getPendingMutations();
    final prefs = await SharedPreferences.getInstance();
    final lastSyncRaw = prefs.getString(_lastSyncKey);
    final lastSync = lastSyncRaw != null ? DateTime.tryParse(lastSyncRaw) : null;

    // Upload any local-only garment images before syncing garment upserts.
    final preparedMutations = <Map<String, dynamic>>[];
    final allGarments = {for (final g in await db.getAllGarments()) g.id: g};

    for (final m in pending) {
      var payloadJson = m.payloadJson;
      if (m.entityType == 'garment' && m.action == 'upsert' && payloadJson != null) {
        final garment = allGarments[m.entityId];
        if (garment != null &&
            (garment.processedImageUrl == null || garment.processedImageUrl!.isEmpty) &&
            garment.remoteImageUrl.isEmpty &&
            garment.localImagePath != null &&
            File(garment.localImagePath!).existsSync()) {
          try {
            final origFile = garment.originalImagePath != null &&
                    garment.originalImagePath!.isNotEmpty &&
                    File(garment.originalImagePath!).existsSync()
                ? File(garment.originalImagePath!)
                : null;
            final uploaded = await api.uploadGarmentImagePair(
              processedFile: File(garment.localImagePath!),
              originalFile: origFile,
            );
            final updated = GarmentModel(
              id: garment.id,
              name: garment.name,
              category: garment.category,
              subType: garment.subType,
              primaryColor: garment.primaryColor,
              primaryColorHex: garment.primaryColorHex,
              secondaryColors: garment.secondaryColors,
              pattern: garment.pattern,
              seasons: garment.seasons,
              formality: garment.formality,
              styleTags: garment.styleTags,
              localImagePath: garment.localImagePath,
              originalImagePath: garment.originalImagePath,
              remoteImageUrl: uploaded.imageUrl,
              originalImageUrl: uploaded.originalImageUrl,
              processedImageUrl: uploaded.processedImageUrl,
              thumbnailUrl: uploaded.thumbnailUrl,
              purchasePrice: garment.purchasePrice,
              currency: garment.currency,
              brand: garment.brand,
              notes: garment.notes,
              isFavorite: garment.isFavorite,
              wearCount: garment.wearCount,
              lastWornAt: garment.lastWornAt,
              syncStatus: 'synced',
              createdAt: garment.createdAt,
              updatedAt: garment.updatedAt,
            );
            await db.upsertGarment(updated, queueSync: false);
            payloadJson = jsonEncode(updated.toCreatePayload());
          } catch (_) {
            // Keep mutation payload; if offline or upload fails, next sync will retry.
          }
        }
      }

      preparedMutations.add({
        'entityType': m.entityType,
        'action': m.action,
        'entityId': m.entityId,
        'clientUpdatedAtUtc': m.clientUpdatedAt.toIso8601String(),
        'payloadJson': payloadJson,
      });
    }

    final response = await api.sync(
      lastSyncedAtUtc: lastSync,
      mutations: preparedMutations,
    );

    if (pending.isNotEmpty) {
      final maxSeq = pending.map((e) => e.seq).reduce((a, b) => a > b ? a : b);
      await db.clearMutationsUpTo(maxSeq);
    }

    final serverGarments = response['garments'] as List<dynamic>? ?? const [];
    for (final raw in serverGarments) {
      final remote = GarmentModel.fromApiJson(raw as Map<String, dynamic>);
      final existing = allGarments[remote.id];
      await db.upsertGarment(
        GarmentModel(
          id: remote.id,
          name: remote.name,
          category: remote.category,
          subType: remote.subType,
          primaryColor: remote.primaryColor,
          primaryColorHex: remote.primaryColorHex,
          secondaryColors: remote.secondaryColors,
          pattern: remote.pattern,
          seasons: remote.seasons,
          formality: remote.formality,
          styleTags: remote.styleTags,
          localImagePath: existing?.localImagePath,
          originalImagePath: existing?.originalImagePath,
          remoteImageUrl: remote.remoteImageUrl,
          originalImageUrl: remote.originalImageUrl,
          processedImageUrl: remote.processedImageUrl,
          thumbnailUrl: remote.thumbnailUrl,
          purchasePrice: remote.purchasePrice,
          currency: remote.currency,
          brand: remote.brand,
          notes: remote.notes,
          isFavorite: remote.isFavorite,
          wearCount: remote.wearCount,
          lastWornAt: remote.lastWornAt,
          syncStatus: 'synced',
          createdAt: remote.createdAt,
          updatedAt: remote.updatedAt,
        ),
        queueSync: false,
      );
    }

    for (final delId in (response['deletedGarmentIds'] as List<dynamic>? ?? const [])) {
      await db.deleteGarment('$delId', queueSync: false);
    }

    final serverOutfits = response['outfits'] as List<dynamic>? ?? const [];
    for (final raw in serverOutfits) {
      final m = raw as Map<String, dynamic>;
      final items = (m['items'] as List<dynamic>? ?? const []).map((ir) {
        final im = ir as Map<String, dynamic>;
        return OutfitItemPlacement(
          id: '${im['id']}',
          garmentId: '${im['garmentId']}',
          slotType: (im['slotType'] as num?)?.toInt() ?? 1,
          positionX: (im['positionX'] as num?)?.toDouble() ?? 0.5,
          positionY: (im['positionY'] as num?)?.toDouble() ?? 0.5,
          scale: (im['scale'] as num?)?.toDouble() ?? 1.0,
          rotationDeg: (im['rotationDeg'] as num?)?.toDouble() ?? 0.0,
          zIndex: (im['zIndex'] as num?)?.toInt() ?? 0,
        );
      }).toList();

      await db.saveOutfit(
        OutfitModel(
          id: '${m['id']}',
          name: '${m['name']}',
          occasion: m['occasion'] as String?,
          reason: m['reason'] as String?,
          weatherSummary: m['weatherSummary'] as String?,
          isAiGenerated: m['isAiGenerated'] as bool? ?? false,
          isFavorite: m['isFavorite'] as bool? ?? false,
          plannedDate: m['plannedDate'] as String?,
          items: items,
          createdAt: DateTime.tryParse('${m['createdAtUtc']}') ?? DateTime.now().toUtc(),
          updatedAt: DateTime.tryParse('${m['updatedAtUtc']}') ?? DateTime.now().toUtc(),
        ),
        queueSync: false,
      );
    }

    for (final delId in (response['deletedOutfitIds'] as List<dynamic>? ?? const [])) {
      await db.deleteOutfit('$delId', queueSync: false);
    }

    final serverLogs = response['wearLogs'] as List<dynamic>? ?? const [];
    for (final raw in serverLogs) {
      final m = raw as Map<String, dynamic>;
      await db.addWearLog(
        WearLogModel(
          id: '${m['id']}',
          outfitId: m['outfitId'] as String?,
          garmentId: m['garmentId'] as String?,
          outfitName: m['outfitName'] as String?,
          garmentName: m['garmentName'] as String?,
          wornDate: '${m['wornDate']}',
          notes: m['notes'] as String?,
          weatherTempC: (m['weatherTempC'] as num?)?.toDouble(),
          weatherCondition: m['weatherCondition'] as String?,
          createdAt: DateTime.tryParse('${m['createdAtUtc']}') ?? DateTime.now().toUtc(),
        ),
        queueSync: false,
      );
    }

    final serverTime = response['serverTimeUtc'] as String?;
    if (serverTime != null) {
      await prefs.setString(_lastSyncKey, serverTime);
    }

    return (response['appliedMutationsCount'] as num?)?.toInt() ?? preparedMutations.length;
  }
}
