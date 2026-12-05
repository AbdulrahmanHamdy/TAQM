import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class GarmentDetailScreen extends ConsumerWidget {
  final String garmentId;

  const GarmentDetailScreen({super.key, required this.garmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final garments = ref.watch(garmentsStreamProvider).value ?? const [];
    final garment = garments.where((g) => g.id == garmentId).firstOrNull;
    final cs = Theme.of(context).colorScheme;

    if (garment == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final cpw = garment.purchasePrice != null && garment.purchasePrice! > 0
        ? garment.purchasePrice! / (garment.wearCount > 0 ? garment.wearCount : 1)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(garment.name),
        actions: [
          IconButton(
            tooltip: l10n.favoritesOnly,
            icon: Icon(
              garment.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: garment.isFavorite ? cs.tertiary : null,
            ),
            onPressed: () async {
              await ref.read(databaseProvider).upsertGarment(
                    GarmentModel(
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
                      remoteImageUrl: garment.remoteImageUrl,
                      thumbnailUrl: garment.thumbnailUrl,
                      purchasePrice: garment.purchasePrice,
                      currency: garment.currency,
                      brand: garment.brand,
                      notes: garment.notes,
                      isFavorite: !garment.isFavorite,
                      wearCount: garment.wearCount,
                      lastWornAt: garment.lastWornAt,
                      createdAt: garment.createdAt,
                      updatedAt: DateTime.now().toUtc(),
                    ),
                  );
            },
          ),
          IconButton(
            tooltip: l10n.editGarment,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDialog(context, ref, garment, l10n),
          ),
          IconButton(
            tooltip: l10n.deleteGarment,
            icon: Icon(Icons.delete_outline_rounded, color: cs.error),
            onPressed: () async {
              await ref.read(databaseProvider).deleteGarment(garment.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaperPatternCard(
              showStitchBorder: true,
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 270,
                child: Hero(
                  tag: 'garment_${garment.id}',
                  child: GarmentImage(garment: garment),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FabricTag(label: garment.category.localizedLabel(l10n), selected: true),
                FabricTag(label: garment.primaryColor, swatchColor: garment.colorValue),
                FabricTag(label: garment.pattern),
                FabricTag(label: l10n.wearCountLabel(garment.wearCount)),
                if (cpw != null)
                  FabricTag(label: '${cpw.toStringAsFixed(0)} ${l10n.egpCurrency} / ×'),
              ],
            ),
            const StitchDivider(height: 28, showCenterPin: true),
            PaperPatternCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SpecRow(label: l10n.subType, value: garment.subType),
                  _SpecRow(label: l10n.seasons, value: garment.seasons.join(', ')),
                  _SpecRow(label: l10n.formality, value: '${garment.formality} / 5'),
                  if (garment.brand != null) _SpecRow(label: l10n.brand, value: garment.brand!),
                  if (garment.purchasePrice != null)
                    _SpecRow(
                      label: l10n.purchasePrice,
                      value: '${garment.purchasePrice!.toStringAsFixed(0)} ${garment.currency}',
                    ),
                  if (garment.notes != null) _SpecRow(label: l10n.notes, value: garment.notes!),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                await ref.read(databaseProvider).addWearLog(
                  WearLogModel(
                    id: const Uuid().v4(),
                    garmentId: garment.id,
                    garmentName: garment.name,
                    wornDate: today,
                    createdAt: DateTime.now().toUtc(),
                  ),
                  garmentIds: [garment.id],
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.loggedTodaySuccess)),
                  );
                }
              },
              icon: const Icon(Icons.today_rounded),
              label: Text(l10n.logWornToday),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    GarmentModel garment,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController(text: garment.name);
    final subCtrl = TextEditingController(text: garment.subType);
    final priceCtrl = TextEditingController(text: garment.purchasePrice?.toString() ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.editGarment),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: l10n.garmentName)),
            const SizedBox(height: 10),
            TextField(controller: subCtrl, decoration: InputDecoration(labelText: l10n.subType)),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.purchasePrice),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.confirm)),
        ],
      ),
    );
    if (saved == true) {
      await ref.read(databaseProvider).upsertGarment(
            GarmentModel(
              id: garment.id,
              name: nameCtrl.text.trim(),
              category: garment.category,
              subType: subCtrl.text.trim(),
              primaryColor: garment.primaryColor,
              primaryColorHex: garment.primaryColorHex,
              secondaryColors: garment.secondaryColors,
              pattern: garment.pattern,
              seasons: garment.seasons,
              formality: garment.formality,
              styleTags: garment.styleTags,
              localImagePath: garment.localImagePath,
              remoteImageUrl: garment.remoteImageUrl,
              thumbnailUrl: garment.thumbnailUrl,
              purchasePrice: double.tryParse(priceCtrl.text.trim()),
              currency: garment.currency,
              brand: garment.brand,
              notes: garment.notes,
              isFavorite: garment.isFavorite,
              wearCount: garment.wearCount,
              lastWornAt: garment.lastWornAt,
              createdAt: garment.createdAt,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    }
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
