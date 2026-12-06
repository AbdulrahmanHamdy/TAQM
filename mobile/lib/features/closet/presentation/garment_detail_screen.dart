import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class GarmentDetailScreen extends ConsumerStatefulWidget {
  final String garmentId;

  const GarmentDetailScreen({super.key, required this.garmentId});

  @override
  ConsumerState<GarmentDetailScreen> createState() => _GarmentDetailScreenState();
}

class _GarmentDetailScreenState extends ConsumerState<GarmentDetailScreen> {
  bool _showOriginal = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final garments = ref.watch(garmentsStreamProvider).value ?? const [];
    final garment = garments.where((g) => g.id == widget.garmentId).firstOrNull;
    final cs = Theme.of(context).colorScheme;

    if (garment == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final hasSeparateOriginal =
        (garment.originalImageUrl != null &&
            garment.originalImageUrl!.isNotEmpty &&
            garment.originalImageUrl != garment.processedImageUrl) ||
        (garment.originalImagePath != null && garment.originalImagePath!.isNotEmpty);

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
              color: garment.isFavorite ? cs.error : null,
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
                      originalImagePath: garment.originalImagePath,
                      remoteImageUrl: garment.remoteImageUrl,
                      originalImageUrl: garment.originalImageUrl,
                      processedImageUrl: garment.processedImageUrl,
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
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 270,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Hero(
                      tag: 'garment_${garment.id}',
                      child: GarmentImage(
                        garment: garment,
                        preferFullResolution: true,
                        showOriginal: _showOriginal,
                      ),
                    ),
                  ),
                  if (hasSeparateOriginal) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: false, label: Text(l10n.processedPhotoBadge)),
                        ButtonSegment(value: true, label: Text(l10n.originalPhotoBadge)),
                      ],
                      selected: {_showOriginal},
                      onSelectionChanged: (s) => setState(() => _showOriginal = s.first),
                    ),
                  ],
                ],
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
            const StitchDivider(height: 28),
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
    GarmentModel g,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController(text: g.name);
    final subCtrl = TextEditingController(text: g.subType);
    final colorCtrl = TextEditingController(text: g.primaryColor);
    final priceCtrl = TextEditingController(text: g.purchasePrice?.toStringAsFixed(0) ?? '');
    var category = g.category;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.editGarment),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: l10n.garmentName)),
                const SizedBox(height: 10),
                DropdownButtonFormField<GarmentCategory>(
                  initialValue: category,
                  decoration: InputDecoration(labelText: l10n.category),
                  items: [
                    for (final c in GarmentCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.localizedLabel(l10n))),
                  ],
                  onChanged: (v) => setLocal(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                TextField(controller: subCtrl, decoration: InputDecoration(labelText: l10n.subType)),
                const SizedBox(height: 10),
                TextField(controller: colorCtrl, decoration: InputDecoration(labelText: l10n.primaryColor)),
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.purchasePrice),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
            FilledButton(
              onPressed: () async {
                await ref.read(databaseProvider).upsertGarment(
                      GarmentModel(
                        id: g.id,
                        name: nameCtrl.text.trim().isEmpty ? g.name : nameCtrl.text.trim(),
                        category: category,
                        subType: subCtrl.text.trim().isEmpty ? g.subType : subCtrl.text.trim(),
                        primaryColor: colorCtrl.text.trim().isEmpty ? g.primaryColor : colorCtrl.text.trim(),
                        primaryColorHex: g.primaryColorHex,
                        secondaryColors: g.secondaryColors,
                        pattern: g.pattern,
                        seasons: g.seasons,
                        formality: g.formality,
                        styleTags: g.styleTags,
                        localImagePath: g.localImagePath,
                        originalImagePath: g.originalImagePath,
                        remoteImageUrl: g.remoteImageUrl,
                        originalImageUrl: g.originalImageUrl,
                        processedImageUrl: g.processedImageUrl,
                        thumbnailUrl: g.thumbnailUrl,
                        purchasePrice: double.tryParse(priceCtrl.text.trim()),
                        currency: g.currency,
                        brand: g.brand,
                        notes: g.notes,
                        isFavorite: g.isFavorite,
                        wearCount: g.wearCount,
                        lastWornAt: g.lastWornAt,
                        createdAt: g.createdAt,
                        updatedAt: DateTime.now().toUtc(),
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(l10n.confirm),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
