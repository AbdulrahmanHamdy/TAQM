import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/core/widgets/flat_lay_outfit_view.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/features/closet/presentation/garment_detail_screen.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';
import 'package:uuid/uuid.dart';

class OutfitCanvasScreen extends ConsumerStatefulWidget {
  final OutfitModel initialOutfit;

  const OutfitCanvasScreen({super.key, required this.initialOutfit});

  @override
  ConsumerState<OutfitCanvasScreen> createState() => _OutfitCanvasScreenState();
}

class _OutfitCanvasScreenState extends ConsumerState<OutfitCanvasScreen> {
  final _flatLayExportKey = GlobalKey();
  late TextEditingController _nameCtrl;
  late List<OutfitItemPlacement> _items;
  String? _selectedItemId;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialOutfit.name);
    _items = List<OutfitItemPlacement>.from(widget.initialOutfit.items);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _recalculateLayout() {
    setState(() {
      _items = FlatLayLayoutCalculator.recalculatePlacements(_items);
    });
  }

  Future<void> _swapItem(OutfitItemPlacement target) async {
    final l10n = AppLocalizations.of(context);
    final closet = ref.read(garmentsStreamProvider).value ?? const [];
    final cat = GarmentCategory.fromInt(target.slotType);
    final compatible = closet.where((g) => g.category == cat && g.id != target.garmentId).toList();
    final sameCat = closet.where((g) => g.category == cat).toList();
    final pool = compatible.isNotEmpty ? compatible : (sameCat.isNotEmpty ? sameCat : closet);

    final chosen = await showModalBottomSheet<GarmentModel>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(l10n.swapPiece, style: Theme.of(context).textTheme.titleMedium),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: pool.length,
                itemBuilder: (context, idx) {
                  final g = pool[idx];
                  return ListTile(
                    leading: SizedBox(width: 48, height: 48, child: GarmentImage(garment: g)),
                    title: Text(g.name),
                    subtitle: Text('${g.primaryColor} • ${g.subType}'),
                    onTap: () => Navigator.pop(ctx, g),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (chosen != null) {
      setState(() {
        final updated = _items
            .map((it) => it.id == target.id ? it.copyWith(garmentId: chosen.id, garment: chosen) : it)
            .toList();
        _items = FlatLayLayoutCalculator.recalculatePlacements(updated);
      });
    }
  }

  Future<void> _shareFlatLay() async {
    if (_isSharing) return;
    setState(() {
      _isSharing = true;
      _selectedItemId = null; // Hide selection highlight before capturing clean export
    });

    try {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final boundary = _flatLayExportKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final outPath = p.join(tempDir.path, 'taqm_flatlay_${DateTime.now().millisecondsSinceEpoch}.png');
      final file = File(outPath);
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(outPath)],
          text: _nameCtrl.text.trim().isEmpty ? 'TAQM (طقم)' : _nameCtrl.text.trim(),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _saveOutfit() async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now().toUtc();
    final updated = OutfitModel(
      id: widget.initialOutfit.id,
      name: _nameCtrl.text.trim().isEmpty ? widget.initialOutfit.name : _nameCtrl.text.trim(),
      occasion: widget.initialOutfit.occasion,
      reason: widget.initialOutfit.reason,
      weatherSummary: widget.initialOutfit.weatherSummary,
      isAiGenerated: widget.initialOutfit.isAiGenerated,
      isFavorite: widget.initialOutfit.isFavorite,
      plannedDate: widget.initialOutfit.plannedDate,
      items: _items,
      createdAt: widget.initialOutfit.createdAt,
      updatedAt: now,
    );

    await ref.read(databaseProvider).saveOutfit(updated, queueSync: true);
    if (ref.read(authProvider).isAuthenticated) {
      ref.read(syncServiceProvider).syncNow().catchError((_) => 0);
    }

    if (mounted) {
      await HangerSaveDialog.show(context, l10n.outfitSaved);
    }
  }

  Future<void> _logWornToday() async {
    final l10n = AppLocalizations.of(context);
    await _saveOutfit();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await ref.read(databaseProvider).addWearLog(
          WearLogModel(
            id: const Uuid().v4(),
            outfitId: widget.initialOutfit.id,
            outfitName: _nameCtrl.text.trim(),
            wornDate: today,
            createdAt: DateTime.now().toUtc(),
          ),
          garmentIds: _items.map((i) => i.garmentId).toList(),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.loggedTodaySuccess)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = _items.where((e) => e.id == _selectedItemId).firstOrNull;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.canvasTitle),
        actions: [
          IconButton(
            tooltip: l10n.recalculateLayout,
            icon: const Icon(Icons.auto_fix_high_outlined),
            onPressed: _recalculateLayout,
          ),
          IconButton(
            tooltip: l10n.shareOutfit,
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share_rounded),
            onPressed: _isSharing ? null : _shareFlatLay,
          ),
          IconButton(
            tooltip: l10n.saveOutfit,
            icon: const Icon(Icons.check_circle_outline_rounded),
            onPressed: _saveOutfit,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.saveOutfit,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.flatLayHint,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: RepaintBoundary(
                key: _flatLayExportKey,
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    children: [
                      FlatLayOutfitView(
                        items: _items,
                        selectedItemId: _selectedItemId,
                        interactive: true,
                        height: constraints.maxHeight,
                        onSelectItem: (item) => setState(() => _selectedItemId = item.id),
                        onDoubleTapItem: _swapItem,
                        onDragItem: (item, deltaNorm) {
                          setState(() {
                            _selectedItemId = item.id;
                            final nx = (item.positionX + deltaNorm.dx).clamp(0.02, 0.78);
                            final ny = (item.positionY + deltaNorm.dy).clamp(0.02, 0.80);
                            _items = _items
                                .map((e) => e.id == item.id
                                    ? e.copyWith(positionX: nx, positionY: ny)
                                    : e)
                                .toList();
                          });
                        },
                      ),
                      PositionedDirectional(
                        bottom: 10,
                        end: 14,
                        child: IgnorePointer(
                          child: Text(
                            'TAQM • طقم',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant.withValues(alpha: 0.55),
                                  letterSpacing: 1.1,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (selected != null && selected.garment != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GarmentDetailScreen(garmentId: selected.garmentId),
                          ),
                        );
                      },
                      icon: const Icon(Icons.info_outline_rounded, size: 18),
                      label: Text(l10n.viewItemDetails),
                    ),
                    TextButton.icon(
                      onPressed: () => _swapItem(selected),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: Text(l10n.swapPiece),
                    ),
                    IconButton(
                      tooltip: 'Scale Down',
                      icon: const Icon(Icons.zoom_out_rounded, size: 20),
                      onPressed: () => setState(() {
                        _items = _items
                            .map((e) => e.id == selected.id
                                ? e.copyWith(scale: (e.scale - 0.1).clamp(0.6, 1.6))
                                : e)
                            .toList();
                      }),
                    ),
                    IconButton(
                      tooltip: 'Scale Up',
                      icon: const Icon(Icons.zoom_in_rounded, size: 20),
                      onPressed: () => setState(() {
                        _items = _items
                            .map((e) => e.id == selected.id
                                ? e.copyWith(scale: (e.scale + 0.1).clamp(0.6, 1.6))
                                : e)
                            .toList();
                      }),
                    ),
                    IconButton(
                      tooltip: 'Rotate',
                      icon: Icon(Icons.rotate_right_rounded, size: 20, color: TaqmColors.softBlueAccent),
                      onPressed: () => setState(() {
                        _items = _items
                            .map((e) => e.id == selected.id
                                ? e.copyWith(rotationDeg: (e.rotationDeg + 6) % 360)
                                : e)
                            .toList();
                      }),
                    ),
                  ],
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saveOutfit,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: Text(l10n.saveOutfit),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _logWornToday,
                      icon: const Icon(Icons.today_rounded),
                      label: Text(l10n.logWornToday),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
