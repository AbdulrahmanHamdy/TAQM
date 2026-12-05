import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/data/local/app_database.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/closet_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('TaqmTheme & Adaptive Palette', () {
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

  group('Offline-first Drift Database', () {
    test('stores garments, queues sync mutations, and updates wear count', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime.now().toUtc();
      final shirt = GarmentModel(
        id: 'g-1',
        name: 'قميص كتان',
        category: GarmentCategory.tops,
        subType: 'Linen Shirt',
        primaryColor: 'Forest Green',
        primaryColorHex: '#163621',
        secondaryColors: const [],
        pattern: 'Solid',
        seasons: const ['Summer'],
        formality: 3,
        styleTags: const ['Tailored'],
        createdAt: now,
        updatedAt: now,
      );

      await db.upsertGarment(shirt, queueSync: true);
      final list = await db.getAllGarments();
      expect(list.length, 1);
      expect(list.first.name, 'قميص كتان');

      final mutations = await db.getPendingMutations();
      expect(mutations.length, 1);
      expect(mutations.first.entityType, 'garment');
      expect(mutations.first.action, 'upsert');

      await db.addWearLog(
        WearLogModel(
          id: 'wl-1',
          garmentId: 'g-1',
          garmentName: 'قميص كتان',
          wornDate: '2026-12-05',
          createdAt: now,
        ),
        garmentIds: const ['g-1'],
      );

      final updated = await db.getAllGarments();
      expect(updated.first.wearCount, 1);
    });
  });

  group('Localization & RTL Closet UI', () {
    testWidgets('renders Arabic RTL closet empty state', (tester) async {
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
      expect(find.text('الدولاب'), findsOneWidget);
      expect(find.text('أضف قطعة'), findsWidgets);

      final dir = Directionality.of(tester.element(find.byType(ClosetScreen)));
      expect(dir, TextDirection.rtl);
    });

    testWidgets('renders English LTR closet labels', (tester) async {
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
      expect(find.text('Closet'), findsOneWidget);
      expect(find.text('Add Piece'), findsWidgets);

      final dir = Directionality.of(tester.element(find.byType(ClosetScreen)));
      expect(dir, TextDirection.ltr);
    });
  });
}
