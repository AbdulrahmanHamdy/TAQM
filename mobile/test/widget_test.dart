import 'dart:io';
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/data/local/app_database.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/data/remote/api_client.dart';
import 'package:taqm_mobile/data/services/background_removal_service.dart';
import 'package:taqm_mobile/data/services/clothing_studio_service.dart';
import 'package:taqm_mobile/data/services/google_auth_helper.dart';
import 'package:taqm_mobile/data/services/sync_service.dart';
import 'package:taqm_mobile/features/closet/presentation/closet_screen.dart';
import 'package:taqm_mobile/features/fit_check/presentation/fit_check_screen.dart';
import 'package:taqm_mobile/features/home/presentation/home_screen.dart';
import 'package:taqm_mobile/features/splash/presentation/splash_screen.dart';
import 'package:taqm_mobile/features/studio/presentation/clothing_studio_screen.dart';
import 'package:taqm_mobile/features/stylist/presentation/stylist_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  GarmentModel sampleGarment(String id, GarmentCategory category, String name) {
    final now = DateTime.now().toUtc();
    return GarmentModel(
      id: id,
      name: name,
      category: category,
      subType: category.name,
      primaryColor: 'Slate',
      primaryColorHex: '#8999AC',
      secondaryColors: const [],
      pattern: 'Solid',
      seasons: const ['AllSeason'],
      formality: 3,
      styleTags: const ['Minimal'],
      originalImageUrl: '/uploads/orig_$id.webp',
      processedImageUrl: '/uploads/proc_$id.png',
      createdAt: now,
      updatedAt: now,
    );
  }

  group('TaqmTheme & Calm Editorial Palette', () {
    test('uses calm Warm Off-White & Soft Blue Accent tokens', () {
      final light = TaqmTheme.light();
      expect(light.scaffoldBackgroundColor, TaqmColors.warmOffWhite);
      expect(light.colorScheme.surface, TaqmColors.softWhite);
      expect(light.colorScheme.primary, TaqmColors.charcoal);
      expect(light.colorScheme.secondaryContainer, TaqmColors.lightStone);
    });

    test('computes restrained accessible adaptive accent from closet colors', () {
      final accent = TaqmTheme.computeAdaptiveAccent(['#163621', '#7B9F63', '#2D5836']);
      final hsl = HSLColor.fromColor(accent);
      expect(hsl.saturation, inInclusiveRange(0.10, 0.45));
      expect(hsl.lightness, inInclusiveRange(0.24, 0.42));
    });

    test('handles monochrome closet gracefully', () {
      final accent = TaqmTheme.computeAdaptiveAccent(['#111111', '#F5F5F5']);
      expect(accent, isA<Color>());
    });
  });

  group('Offline-first Drift Database & Permanent Image URLs', () {
    test('stores original and processed PNG URLs, queues sync, and updates wear count', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final shirt = sampleGarment('g-1', GarmentCategory.tops, 'قميص كتان');
      await db.upsertGarment(shirt, queueSync: true);
      final list = await db.getAllGarments();
      expect(list.length, 1);
      expect(list.first.name, 'قميص كتان');
      expect(list.first.originalImageUrl, '/uploads/orig_g-1.webp');
      expect(list.first.processedImageUrl, '/uploads/proc_g-1.png');

      final mutations = await db.getPendingMutations();
      expect(mutations.length, 1);
      expect(mutations.first.entityType, 'garment');
      expect(mutations.first.action, 'upsert');

      await db.addWearLog(
        WearLogModel(
          id: 'wl-1',
          garmentId: 'g-1',
          garmentName: 'قميص كتان',
          wornDate: '2026-12-06',
          createdAt: DateTime.now().toUtc(),
        ),
        garmentIds: const ['g-1'],
      );

      final updated = await db.getAllGarments();
      expect(updated.first.wearCount, 1);
    });
  });

  group('Flat-Lay Outfit Layout Calculator', () {
    test('arranges tops, outerwear, bottoms, shoes, and accessories cleanly', () {
      final top = sampleGarment('t1', GarmentCategory.tops, 'White Tee');
      final jacket = sampleGarment('j1', GarmentCategory.outerwear, 'Charcoal Blazer');
      final pants = sampleGarment('b1', GarmentCategory.bottoms, 'Stone Trousers');
      final shoes = sampleGarment('s1', GarmentCategory.shoes, 'Loafers');
      final bag = sampleGarment('a1', GarmentCategory.accessories, 'Leather Tote');

      final arranged = FlatLayLayoutCalculator.arrange([top, jacket, pants, shoes, bag]);
      expect(arranged.length, 5);

      final topPos = arranged.firstWhere((e) => e.garmentId == 't1');
      final bottomPos = arranged.firstWhere((e) => e.garmentId == 'b1');
      final shoesPos = arranged.firstWhere((e) => e.garmentId == 's1');
      final bagPos = arranged.firstWhere((e) => e.garmentId == 'a1');

      expect(topPos.positionY, lessThan(bottomPos.positionY));
      expect(bottomPos.positionY, lessThan(shoesPos.positionY));
      expect(bagPos.positionX, greaterThan(0.5));
    });

    testWidgets('FlatLayOutfitView displays bottom color combo pill like Cream + Navy', (tester) async {
      final now = DateTime.now().toUtc();
      final creamTop = GarmentModel(
        id: 'c1',
        name: 'Cream Henley',
        category: GarmentCategory.tops,
        subType: 'Henley',
        primaryColor: 'Cream',
        primaryColorHex: '#EBE5D8',
        secondaryColors: const [],
        pattern: 'Solid',
        seasons: const ['AllSeason'],
        formality: 3,
        styleTags: const [],
        createdAt: now,
        updatedAt: now,
      );
      final navyPants = GarmentModel(
        id: 'n1',
        name: 'Navy Chinos',
        category: GarmentCategory.bottoms,
        subType: 'Chinos',
        primaryColor: 'Navy',
        primaryColorHex: '#1D293D',
        secondaryColors: const [],
        pattern: 'Solid',
        seasons: const ['AllSeason'],
        formality: 3,
        styleTags: const [],
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: TaqmTheme.light(),
          home: Scaffold(
            body: FlatLayOutfitView(
              items: FlatLayLayoutCalculator.arrange([creamTop, navyPants]),
              height: 320,
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Cream + Navy'), findsOneWidget);
    });

    test('trimTransparentBorders crops transparent padding tightly around garment', () {
      final canvas = img.Image(width: 100, height: 100, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));
      for (var y = 30; y < 60; y++) {
        for (var x = 40; x < 70; x++) {
          canvas.setPixelRgba(x, y, 235, 229, 216, 255);
        }
      }
      final trimmed = BackgroundRemovalService.trimTransparentBorders(canvas);
      expect(trimmed.width, lessThan(60));
      expect(trimmed.height, lessThan(60));
    });
  });

  group('Localization, RTL, Home, Wardrobe, & Fit Check UI', () {
    testWidgets('renders Arabic RTL wardrobe empty state', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
            pendingMutationsCountProvider.overrideWith((_) => Stream.value(0)),
            isOnlineProvider.overrideWith((_) => Stream.value(true)),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const ClosetScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('دولابي'), findsOneWidget);
      expect(find.text('أضف قطعة'), findsWidgets);

      final dir = Directionality.of(tester.element(find.byType(ClosetScreen)));
      expect(dir, TextDirection.rtl);
    });

    testWidgets('renders English LTR wardrobe labels', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
            pendingMutationsCountProvider.overrideWith((_) => Stream.value(0)),
            isOnlineProvider.overrideWith((_) => Stream.value(true)),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const ClosetScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('My Wardrobe'), findsOneWidget);
      expect(find.text('Add Piece'), findsWidgets);

      final dir = Directionality.of(tester.element(find.byType(ClosetScreen)));
      expect(dir, TextDirection.ltr);
    });

    testWidgets('renders HomeScreen in English with Fit Check AI and Today Outfit', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
            outfitsStreamProvider.overrideWith((_) => Stream.value(const <OutfitModel>[])),
            wearLogsStreamProvider.overrideWith((_) => Stream.value(const <WearLogModel>[])),
            weatherForecastProvider.overrideWith((_) async => const []),
            pendingMutationsCountProvider.overrideWith((_) => Stream.value(0)),
            isOnlineProvider.overrideWith((_) => Stream.value(true)),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const HomeScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Fit Check AI'), findsOneWidget);
      expect(find.text('Clothing Photo Studio'), findsOneWidget);
      expect(find.text("Today's Outfit"), findsOneWidget);
    });

    testWidgets('renders FitCheckScreen in Arabic RTL with privacy assurance', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
            isOnlineProvider.overrideWith((_) => Stream.value(true)),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const FitCheckScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('فحص الإطلالة بالذكاء الاصطناعي'), findsOneWidget);
      expect(find.text('قيّم الإطلالة'), findsOneWidget);
    });

    testWidgets('renders ClothingStudioScreen in English and Arabic RTL with item chips', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studioPhotosStreamProvider.overrideWith((_) => Stream.value(const <StudioPhotoModel>[])),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const ClothingStudioScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Clothing Photo Studio'), findsOneWidget);
      expect(find.text('100% Free On-Device'), findsOneWidget);
      expect(find.text('T-shirt'), findsOneWidget);
      expect(find.text('Shoes'), findsOneWidget);
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            studioPhotosStreamProvider.overrideWith((_) => Stream.value(const <StudioPhotoModel>[])),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const ClothingStudioScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('استوديو تصوير الملابس'), findsOneWidget);
      expect(find.text('مجاني 100% على جهازك'), findsOneWidget);
      expect(find.text('تيشيرت'), findsOneWidget);
    });
  });

  group('Google Sign-In Error Mapping & Auth Config Safety', () {
    test('maps cancellation, missing OAuth config, Firebase exceptions, and backend 503 cleanly', () {
      expect(
        GoogleAuthHelper.mapGoogleException(
          const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
        ),
        contains('canceled'),
      );
      expect(
        GoogleAuthHelper.mapGoogleException(
          const GoogleSignInException(code: GoogleSignInExceptionCode.clientConfigurationError),
        ),
        contains('google-services.json'),
      );
      expect(
        GoogleAuthHelper.mapFirebaseAuthException(
          FirebaseAuthException(code: 'account-exists-with-different-credential'),
        ),
        contains('different sign-in method'),
      );
      expect(
        GoogleAuthHelper.formatAuthError(
          ApiException('Google not configured', statusCode: 503),
          isArabic: true,
        ),
        contains('GoogleAuth:ClientId'),
      );
    });
  });

  group('Free On-Device Clothing Photo Studio Engine & Persistence', () {
    test('preserves original file, crops transparent PNG, enhances contrast, and supports cancellation', () async {
      final tempDir = await Directory.systemTemp.createTemp('taqm_studio_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final canvas = img.Image(width: 140, height: 140, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));
      img.fillRect(canvas, x1: 45, y1: 40, x2: 95, y2: 100, color: img.ColorRgba8(35, 55, 95, 255));

      final sourcePath = p.join(tempDir.path, 'user_camera_shirt.png');
      final origBytes = img.encodePng(canvas);
      await File(sourcePath).writeAsBytes(origBytes, flush: true);

      final service = ClothingStudioService();
      final result = await service.processPhoto(
        sourceFile: File(sourcePath),
        outputDirectoryOverride: Directory(p.join(tempDir.path, 'studio_out')),
        skipMlKitForTest: true,
      );

      expect(File(sourcePath).readAsBytesSync(), origBytes); // Never overwrites original
      expect(File(result.originalCopyPath).existsSync(), isTrue);
      expect(File(result.studioPngPath).existsSync(), isTrue);
      expect(result.backgroundRemoved, isTrue);

      final decodedOut = img.decodePng(File(result.studioPngPath).readAsBytesSync());
      expect(decodedOut, isNotNull);
      expect(decodedOut!.width, lessThan(140)); // Excess empty transparent border trimmed tightly

      final canceled = StudioCancellationToken()..cancel();
      expect(
        () => service.processPhoto(
          sourceFile: File(sourcePath),
          cancelToken: canceled,
          outputDirectoryOverride: Directory(p.join(tempDir.path, 'studio_canceled')),
          skipMlKitForTest: true,
        ),
        throwsA(isA<StudioCancellationException>()),
      );
    });

    test('persists and deletes StudioPhotos cleanly in Drift database v3', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime.now().toUtc();
      await db.upsertStudioPhoto(
        StudioPhotoModel(
          id: 'st-1',
          itemType: 'Jacket',
          originalPath: '/tmp/orig.jpg',
          studioPngPath: '/tmp/studio.png',
          dominantColorHex: '#30343B',
          dominantColorName: 'Charcoal',
          backgroundRemoved: true,
          enhancementMethod: 'on_device_studio_enhance',
          createdAt: now,
        ),
      );

      final saved = await db.getAllStudioPhotos();
      expect(saved.length, 1);
      expect(saved.first.itemType, 'Jacket');

      await db.deleteStudioPhoto('st-1');
      final afterDelete = await db.getAllStudioPhotos();
      expect(afterDelete, isEmpty);
    });

    test('recomposes cutout with studio filter, pure white backdrop, and shadow cleanly', () async {
      final tempDir = await Directory.systemTemp.createTemp('taqm_composer_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final canvas = img.Image(width: 100, height: 100, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));
      img.fillRect(canvas, x1: 25, y1: 25, x2: 75, y2: 75, color: img.ColorRgba8(40, 70, 110, 255));

      final sourcePath = p.join(tempDir.path, 'composer_src.png');
      await File(sourcePath).writeAsBytes(img.encodePng(canvas), flush: true);

      final service = ClothingStudioService();
      final outDir = Directory(p.join(tempDir.path, 'out'));
      final draft = await service.processPhoto(
        sourceFile: File(sourcePath),
        outputDirectoryOverride: outDir,
        skipMlKitForTest: true,
      );

      final recomposed = await service.recompose(
        current: draft,
        filterPreset: StudioFilterPreset.warmEditorial,
        backdropPreset: StudioBackdropPreset.pureWhite,
        includeShadow: true,
        outputDirectoryOverride: outDir,
      );

      final decoded = img.decodePng(File(recomposed.studioPngPath).readAsBytesSync())!;
      final corner = decoded.getPixel(1, 1);
      expect(corner.r.toInt(), 255);
      expect(corner.g.toInt(), 255);
      expect(corner.b.toInt(), 255);
      expect(corner.a.toInt(), 255);
    });

    testWidgets('StylistScreen adapts empty closet message to Male profile & shows single outfit CTA', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
            outfitsStreamProvider.overrideWith((_) => Stream.value(const <OutfitModel>[])),
            weatherForecastProvider.overrideWith((_) async => const []),
            preferencesProvider.overrideWith(_TestMalePrefsNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const StylistScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('صمّملي طقم'), findsOneWidget);

      await tester.tap(find.text('صمّملي طقم'));
      await tester.pump();
      expect(find.textContaining('تيشيرت أو قميص'), findsOneWidget);
    });

    testWidgets('FlatLayOutfitView applies Flutter ColorFiltered studio filters without paid images', (tester) async {
      final top = sampleGarment('f1', GarmentCategory.tops, 'Polo');
      final bottom = sampleGarment('f2', GarmentCategory.bottoms, 'Trousers');
      final shoes = sampleGarment('f3', GarmentCategory.shoes, 'White Sneakers');

      await tester.pumpWidget(
        MaterialApp(
          theme: TaqmTheme.light(),
          home: Scaffold(
            body: FlatLayOutfitView(
              items: FlatLayLayoutCalculator.arrange([top, bottom, shoes]),
              height: 400,
              visualFilter: OutfitVisualFilter.warmEditorial,
              backdrop: OutfitStudioBackdrop.studioWall,
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(ColorFiltered), findsWidgets);
    });

    testWidgets('StylistScreen automatically falls back to Smart Local Match when offline or AI fails', (tester) async {
      final top = sampleGarment('t-local', GarmentCategory.tops, 'Cream Shirt');
      final bottom = sampleGarment('b-local', GarmentCategory.bottoms, 'Navy Pants');
      final shoes = sampleGarment('s-local', GarmentCategory.shoes, 'Brown Loafers');
      final memDb = AppDatabase(NativeDatabase.memory());
      addTearDown(memDb.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garmentsStreamProvider.overrideWith((_) => Stream.value([top, bottom, shoes])),
            outfitsStreamProvider.overrideWith((_) => Stream.value(const <OutfitModel>[])),
            weatherForecastProvider.overrideWith((_) async => const []),
            pendingMutationsCountProvider.overrideWith((_) => Stream.value(0)),
            preferencesProvider.overrideWith(_TestMalePrefsNotifier.new),
            authProvider.overrideWith(_TestGuestAuthNotifier.new),
            syncServiceProvider.overrideWithValue(_OfflineSyncStub(memDb, top)),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const StylistScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.ensureVisible(find.text('صمّملي طقم'));
      await tester.tap(find.text('صمّملي طقم'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pump();

      expect(find.text('طقم منسق لك'), findsOneWidget);
      expect(find.byType(FlatLayOutfitView), findsOneWidget);
    });

    testWidgets('SplashScreen renders brand crest & HomeScreen theme toggle switches dark/light mode', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_TestGuestAuthNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            darkTheme: TaqmTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const SplashScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('طقم'), findsOneWidget);
      // Advance past the 950ms splash timer safely without routing error in standalone MaterialApp
      await tester.pump(const Duration(seconds: 1));

      final container = ProviderContainer(
        overrides: [
          garmentsStreamProvider.overrideWith((_) => Stream.value(const <GarmentModel>[])),
          outfitsStreamProvider.overrideWith((_) => Stream.value(const <OutfitModel>[])),
          wearLogsStreamProvider.overrideWith((_) => Stream.value(const <WearLogModel>[])),
          weatherForecastProvider.overrideWith((_) async => const []),
          pendingMutationsCountProvider.overrideWith((_) => Stream.value(0)),
          isOnlineProvider.overrideWith((_) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: TaqmTheme.light(),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pump();
      expect(container.read(preferencesProvider).themeMode, ThemeMode.dark);
    });
  });
}

class _OfflineSyncStub extends SyncService {
  _OfflineSyncStub(AppDatabase db, GarmentModel _)
      : super(db: db, api: TaqmApiClient(tokens: TokenStorage()), tokens: TokenStorage());

  @override
  Future<bool> isOnline() async => false;
}

class _TestGuestAuthNotifier extends AuthNotifier {
  @override
  AuthSessionState build() => const AuthSessionState(
        initialized: true,
        isOfflineGuest: true,
      );
}

class _TestMalePrefsNotifier extends AppPreferencesNotifier {
  @override
  AppPreferencesState build() => AppPreferencesState(
        locale: const Locale('ar'),
        themeMode: ThemeMode.light,
        city: TaqmTheme.computeAdaptiveAccent(['#30343B']).hashCode == 0
            ? throw StateError('unreachable')
            : super.build().city,
        gender: UserGender.male,
      );
}
