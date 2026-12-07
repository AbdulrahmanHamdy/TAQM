import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

part 'app_database.g.dart';

class Garments extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get category => integer()();
  TextColumn get subType => text()();
  TextColumn get primaryColor => text()();
  TextColumn get primaryColorHex => text()();
  TextColumn get secondaryColorsJson => text().withDefault(const Constant('[]'))();
  TextColumn get pattern => text().withDefault(const Constant('Solid'))();
  TextColumn get seasonsJson => text().withDefault(const Constant('["AllSeason"]'))();
  IntColumn get formality => integer().withDefault(const Constant(3))();
  TextColumn get styleTagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get localImagePath => text().nullable()();
  TextColumn get originalImagePath => text().nullable()();
  TextColumn get remoteImageUrl => text().withDefault(const Constant(''))();
  TextColumn get originalImageUrl => text().nullable()();
  TextColumn get processedImageUrl => text().nullable()();
  TextColumn get thumbnailUrl => text().nullable()();
  RealColumn get purchasePrice => real().nullable()();
  TextColumn get currency => text().withDefault(const Constant('EGP'))();
  TextColumn get brand => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get wearCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastWornAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Outfits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get occasion => text().nullable()();
  TextColumn get reason => text().nullable()();
  TextColumn get weatherSummary => text().nullable()();
  BoolColumn get isAiGenerated => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  TextColumn get plannedDate => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class OutfitItems extends Table {
  TextColumn get id => text()();
  TextColumn get outfitId => text()();
  TextColumn get garmentId => text()();
  IntColumn get slotType => integer()();
  RealColumn get positionX => real()();
  RealColumn get positionY => real()();
  RealColumn get scale => real().withDefault(const Constant(1.0))();
  RealColumn get rotationDeg => real().withDefault(const Constant(0.0))();
  IntColumn get zIndex => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class WearLogs extends Table {
  TextColumn get id => text()();
  TextColumn get outfitId => text().nullable()();
  TextColumn get garmentId => text().nullable()();
  TextColumn get outfitName => text().nullable()();
  TextColumn get garmentName => text().nullable()();
  TextColumn get wornDate => text()();
  TextColumn get notes => text().nullable()();
  RealColumn get weatherTempC => real().nullable()();
  TextColumn get weatherCondition => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PendingMutations extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get entityType => text()(); // garment | outfit | wearlog
  TextColumn get entityId => text()();
  TextColumn get action => text()(); // upsert | delete
  TextColumn get payloadJson => text().nullable()();
  DateTimeColumn get clientUpdatedAt => dateTime()();
}

class StudioPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get itemType => text().withDefault(const Constant('T-shirt'))();
  TextColumn get originalPath => text()();
  TextColumn get studioPngPath => text()();
  TextColumn get dominantColorHex => text().withDefault(const Constant('#8999AC'))();
  TextColumn get dominantColorName => text().withDefault(const Constant('Neutral'))();
  BoolColumn get backgroundRemoved => boolean().withDefault(const Constant(true))();
  TextColumn get enhancementMethod => text().withDefault(const Constant('on_device_studio_enhance'))();
  TextColumn get garmentId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Garments, Outfits, OutfitItems, WearLogs, PendingMutations, StudioPhotos])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(garments, garments.originalImagePath);
            await m.addColumn(garments, garments.originalImageUrl);
            await m.addColumn(garments, garments.processedImageUrl);
          }
          if (from < 3) {
            await m.createTable(studioPhotos);
          }
        },
      );

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'taqm_closet.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }

  Stream<List<GarmentModel>> watchGarments() {
    final q = (select(garments)
      ..where((g) => g.isDeleted.equals(false))
      ..orderBy([(g) => OrderingTerm.desc(g.createdAt)]));
    return q.watch().map((rows) => rows.map(_mapGarment).toList());
  }

  Future<List<GarmentModel>> getAllGarments() async {
    final rows = await (select(garments)
          ..where((g) => g.isDeleted.equals(false))
          ..orderBy([(g) => OrderingTerm.desc(g.createdAt)]))
        .get();
    return rows.map(_mapGarment).toList();
  }

  Future<void> upsertGarment(GarmentModel model, {bool queueSync = true}) async {
    await transaction(() async {
      await into(garments).insertOnConflictUpdate(
        GarmentsCompanion(
          id: Value(model.id),
          name: Value(model.name),
          category: Value(model.category.apiValue),
          subType: Value(model.subType),
          primaryColor: Value(model.primaryColor),
          primaryColorHex: Value(model.primaryColorHex),
          secondaryColorsJson: Value(jsonEncode(model.secondaryColors)),
          pattern: Value(model.pattern),
          seasonsJson: Value(jsonEncode(model.seasons)),
          formality: Value(model.formality),
          styleTagsJson: Value(jsonEncode(model.styleTags)),
          localImagePath: Value(model.localImagePath),
          originalImagePath: Value(model.originalImagePath),
          remoteImageUrl: Value(model.remoteImageUrl),
          originalImageUrl: Value(model.originalImageUrl),
          processedImageUrl: Value(model.processedImageUrl),
          thumbnailUrl: Value(model.thumbnailUrl),
          purchasePrice: Value(model.purchasePrice),
          currency: Value(model.currency),
          brand: Value(model.brand),
          notes: Value(model.notes),
          isFavorite: Value(model.isFavorite),
          wearCount: Value(model.wearCount),
          lastWornAt: Value(model.lastWornAt),
          isDeleted: const Value(false),
          syncStatus: Value(queueSync ? 'pending' : 'synced'),
          createdAt: Value(model.createdAt),
          updatedAt: Value(model.updatedAt),
        ),
      );
      if (queueSync) {
        await enqueueMutation('garment', model.id, 'upsert', jsonEncode(model.toCreatePayload()));
      }
    });
  }

  Future<void> deleteGarment(String id, {bool queueSync = true}) async {
    await transaction(() async {
      await (update(garments)..where((g) => g.id.equals(id))).write(
        GarmentsCompanion(
          isDeleted: const Value(true),
          syncStatus: Value(queueSync ? 'pending' : 'synced'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      if (queueSync) {
        await enqueueMutation('garment', id, 'delete', null);
      }
    });
  }

  Stream<List<OutfitModel>> watchOutfits() {
    return (select(outfits)
          ..where((o) => o.isDeleted.equals(false))
          ..orderBy([(o) => OrderingTerm.desc(o.updatedAt)]))
        .watch()
        .asyncMap((rows) async {
      final allGarments = {for (final g in await getAllGarments()) g.id: g};
      final result = <OutfitModel>[];
      for (final row in rows) {
        final itemRows = await (select(outfitItems)
              ..where((oi) => oi.outfitId.equals(row.id))
              ..orderBy([(oi) => OrderingTerm.asc(oi.zIndex)]))
            .get();
        result.add(OutfitModel(
          id: row.id,
          name: row.name,
          occasion: row.occasion,
          reason: row.reason,
          weatherSummary: row.weatherSummary,
          isAiGenerated: row.isAiGenerated,
          isFavorite: row.isFavorite,
          plannedDate: row.plannedDate,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          items: itemRows
              .map((ir) => OutfitItemPlacement(
                    id: ir.id,
                    garmentId: ir.garmentId,
                    slotType: ir.slotType,
                    positionX: ir.positionX,
                    positionY: ir.positionY,
                    scale: ir.scale,
                    rotationDeg: ir.rotationDeg,
                    zIndex: ir.zIndex,
                    garment: allGarments[ir.garmentId],
                  ))
              .toList(),
        ));
      }
      return result;
    });
  }

  Future<void> saveOutfit(OutfitModel outfit, {bool queueSync = true}) async {
    await transaction(() async {
      await into(outfits).insertOnConflictUpdate(
        OutfitsCompanion(
          id: Value(outfit.id),
          name: Value(outfit.name),
          occasion: Value(outfit.occasion),
          reason: Value(outfit.reason),
          weatherSummary: Value(outfit.weatherSummary),
          isAiGenerated: Value(outfit.isAiGenerated),
          isFavorite: Value(outfit.isFavorite),
          plannedDate: Value(outfit.plannedDate),
          isDeleted: const Value(false),
          syncStatus: Value(queueSync ? 'pending' : 'synced'),
          createdAt: Value(outfit.createdAt),
          updatedAt: Value(outfit.updatedAt),
        ),
      );
      await (delete(outfitItems)..where((oi) => oi.outfitId.equals(outfit.id))).go();
      for (final item in outfit.items) {
        await into(outfitItems).insert(
          OutfitItemsCompanion(
            id: Value(item.id),
            outfitId: Value(outfit.id),
            garmentId: Value(item.garmentId),
            slotType: Value(item.slotType),
            positionX: Value(item.positionX),
            positionY: Value(item.positionY),
            scale: Value(item.scale),
            rotationDeg: Value(item.rotationDeg),
            zIndex: Value(item.zIndex),
          ),
        );
      }
      if (queueSync) {
        await enqueueMutation('outfit', outfit.id, 'upsert', jsonEncode(outfit.toSavePayload()));
      }
    });
  }

  Future<void> setOutfitPlannedDate(String outfitId, String? plannedDate) async {
    await transaction(() async {
      await (update(outfits)..where((o) => o.id.equals(outfitId))).write(
        OutfitsCompanion(
          plannedDate: Value(plannedDate),
          syncStatus: const Value('pending'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
    });
    final list = await watchOutfits().first;
    final found = list.where((o) => o.id == outfitId).firstOrNull;
    if (found != null) {
      await enqueueMutation('outfit', found.id, 'upsert', jsonEncode(found.toSavePayload()));
    }
  }

  Future<void> deleteOutfit(String outfitId, {bool queueSync = true}) async {
    await transaction(() async {
      await (update(outfits)..where((o) => o.id.equals(outfitId))).write(
        OutfitsCompanion(
          isDeleted: const Value(true),
          syncStatus: Value(queueSync ? 'pending' : 'synced'),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      if (queueSync) {
        await enqueueMutation('outfit', outfitId, 'delete', null);
      }
    });
  }

  Stream<List<WearLogModel>> watchWearLogs() {
    return (select(wearLogs)
          ..where((w) => w.isDeleted.equals(false))
          ..orderBy([(w) => OrderingTerm.desc(w.wornDate), (w) => OrderingTerm.desc(w.createdAt)]))
        .watch()
        .map((rows) => rows
            .map((r) => WearLogModel(
                  id: r.id,
                  outfitId: r.outfitId,
                  garmentId: r.garmentId,
                  outfitName: r.outfitName,
                  garmentName: r.garmentName,
                  wornDate: r.wornDate,
                  notes: r.notes,
                  weatherTempC: r.weatherTempC,
                  weatherCondition: r.weatherCondition,
                  createdAt: r.createdAt,
                ))
            .toList());
  }

  Future<void> addWearLog(WearLogModel log, {List<String> garmentIds = const [], bool queueSync = true}) async {
    final now = DateTime.now().toUtc();
    await transaction(() async {
      await into(wearLogs).insertOnConflictUpdate(
        WearLogsCompanion(
          id: Value(log.id),
          outfitId: Value(log.outfitId),
          garmentId: Value(log.garmentId),
          outfitName: Value(log.outfitName),
          garmentName: Value(log.garmentName),
          wornDate: Value(log.wornDate),
          notes: Value(log.notes),
          weatherTempC: Value(log.weatherTempC),
          weatherCondition: Value(log.weatherCondition),
          isDeleted: const Value(false),
          syncStatus: Value(queueSync ? 'pending' : 'synced'),
          createdAt: Value(log.createdAt),
          updatedAt: Value(now),
        ),
      );

      final ids = {...garmentIds, if (log.garmentId != null) log.garmentId!};
      for (final gid in ids) {
        final existing = await (select(garments)..where((g) => g.id.equals(gid))).getSingleOrNull();
        if (existing != null) {
          await (update(garments)..where((g) => g.id.equals(gid))).write(
            GarmentsCompanion(
              wearCount: Value(existing.wearCount + 1),
              lastWornAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }

      if (queueSync) {
        await enqueueMutation(
          'wearlog',
          log.id,
          'upsert',
          jsonEncode({
            'clientId': log.id,
            'outfitId': log.outfitId,
            'garmentId': log.garmentId,
            'wornDate': log.wornDate,
            'notes': log.notes,
            'weatherTempC': log.weatherTempC,
            'weatherCondition': log.weatherCondition,
          }),
        );
      }
    });
  }

  Future<void> enqueueMutation(String entityType, String entityId, String action, String? payloadJson) async {
    await (delete(pendingMutations)
          ..where((m) => m.entityType.equals(entityType) & m.entityId.equals(entityId)))
        .go();
    await into(pendingMutations).insert(
      PendingMutationsCompanion(
        entityType: Value(entityType),
        entityId: Value(entityId),
        action: Value(action),
        payloadJson: Value(payloadJson),
        clientUpdatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Stream<int> watchPendingMutationCount() =>
      select(pendingMutations).watch().map((rows) => rows.length);

  Future<List<PendingMutation>> getPendingMutations() =>
      (select(pendingMutations)..orderBy([(m) => OrderingTerm.asc(m.seq)])).get();

  Future<void> clearMutationsUpTo(int maxSeq) async {
    await (delete(pendingMutations)..where((m) => m.seq.isSmallerOrEqualValue(maxSeq))).go();
  }

  Future<void> clearAllLocalData() async {
    await transaction(() async {
      await delete(pendingMutations).go();
      await delete(wearLogs).go();
      await delete(outfitItems).go();
      await delete(outfits).go();
      await delete(garments).go();
      await delete(studioPhotos).go();
    });
  }

  Stream<List<StudioPhotoModel>> watchStudioPhotos() {
    final q = select(studioPhotos)..orderBy([(s) => OrderingTerm.desc(s.createdAt)]);
    return q.watch().map((rows) => rows.map(_mapStudioPhoto).toList());
  }

  Future<List<StudioPhotoModel>> getAllStudioPhotos() async {
    final rows = await (select(studioPhotos)..orderBy([(s) => OrderingTerm.desc(s.createdAt)])).get();
    return rows.map(_mapStudioPhoto).toList();
  }

  Future<void> upsertStudioPhoto(StudioPhotoModel model) async {
    await into(studioPhotos).insertOnConflictUpdate(
      StudioPhotosCompanion(
        id: Value(model.id),
        itemType: Value(model.itemType),
        originalPath: Value(model.originalPath),
        studioPngPath: Value(model.studioPngPath),
        dominantColorHex: Value(model.dominantColorHex),
        dominantColorName: Value(model.dominantColorName),
        backgroundRemoved: Value(model.backgroundRemoved),
        enhancementMethod: Value(model.enhancementMethod),
        garmentId: Value(model.garmentId),
        createdAt: Value(model.createdAt),
      ),
    );
  }

  Future<void> deleteStudioPhoto(String id) async {
    await (delete(studioPhotos)..where((s) => s.id.equals(id))).go();
  }

  StudioPhotoModel _mapStudioPhoto(StudioPhoto r) => StudioPhotoModel(
        id: r.id,
        itemType: r.itemType,
        originalPath: r.originalPath,
        studioPngPath: r.studioPngPath,
        dominantColorHex: r.dominantColorHex,
        dominantColorName: r.dominantColorName,
        backgroundRemoved: r.backgroundRemoved,
        enhancementMethod: r.enhancementMethod,
        garmentId: r.garmentId,
        createdAt: r.createdAt,
      );

  GarmentModel _mapGarment(Garment r) => GarmentModel(
        id: r.id,
        name: r.name,
        category: GarmentCategory.fromInt(r.category),
        subType: r.subType,
        primaryColor: r.primaryColor,
        primaryColorHex: r.primaryColorHex,
        secondaryColors: GarmentModel.decodeList(r.secondaryColorsJson),
        pattern: r.pattern,
        seasons: GarmentModel.decodeList(r.seasonsJson),
        formality: r.formality,
        styleTags: GarmentModel.decodeList(r.styleTagsJson),
        localImagePath: r.localImagePath,
        originalImagePath: r.originalImagePath,
        remoteImageUrl: r.remoteImageUrl,
        originalImageUrl: r.originalImageUrl,
        processedImageUrl: r.processedImageUrl,
        thumbnailUrl: r.thumbnailUrl,
        purchasePrice: r.purchasePrice,
        currency: r.currency,
        brand: r.brand,
        notes: r.notes,
        isFavorite: r.isFavorite,
        wearCount: r.wearCount,
        lastWornAt: r.lastWornAt,
        syncStatus: r.syncStatus,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      );
}
