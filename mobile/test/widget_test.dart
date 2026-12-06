import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/data/local/app_database.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/data/services/background_removal_service.dart';
import 'package:taqm_mobile/features/closet/presentation/closet_screen.dart';
import 'package:taqm_mobile/features/fit_check/presentation/fit_check_screen.dart';
import 'package:taqm_mobile/features/home/presentation/home_screen.dart';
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
  });
}
