import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taqm_mobile/core/widgets/garment_image.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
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
  late TextEditingController _nameCtrl;
  late List<OutfitItemPlacement> _items;
  String? _selectedItemId;
  bool _showMannequin = true;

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

  Future<void> _swapItem(OutfitItemPlacement target) async {
    final l10n = AppLocalizations.of(context);
    final closet = ref.read(garmentsStreamProvider).value ?? const [];
    final cat = GarmentCategory.fromInt(target.slotType);
    final alternatives = closet.where((g) => g.category == cat).toList();
    final pool = alternatives.isNotEmpty ? alternatives : closet;

    final chosen = await showModalBottomSheet<GarmentModel>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.swapPiece, style: Theme.of(context).textTheme.titleMedium),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: pool.length,
                itemBuilder: (context, idx) {
                  final g = pool[idx];
                  return ListTile(
                    leading: SizedBox(width: 44, height: 44, child: GarmentImage(garment: g)),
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
        _items = _items
            .map((it) => it.id == target.id ? it.copyWith(garmentId: chosen.id, garment: chosen) : it)
            .toList();
      });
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
    final cs = Theme.of(context).colorScheme;
    final selected = _items.where((e) => e.id == _selectedItemId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.canvasTitle),
        actions: [
          IconButton(
            tooltip: l10n.mannequinToggle,
            icon: Icon(_showMannequin ? Icons.accessibility_new_rounded : Icons.grid_off_rounded),
            onPressed: () => setState(() => _showMannequin = !_showMannequin),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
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
                  l10n.canvasHint,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: PaperPatternCard(
                    showStitchBorder: true,
                    padding: EdgeInsets.zero,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (_showMannequin)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MannequinSilhouettePainter(
                                color: cs.outline.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        for (final item in _items)
                          if (item.garment != null)
                            Positioned(
                              left: (item.positionX * w).clamp(8.0, w - 120),
                              top: (item.positionY * h).clamp(8.0, h - 120),
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedItemId = item.id),
                                onDoubleTap: () => _swapItem(item),
                                onPanUpdate: (details) {
                                  setState(() {
                                    _selectedItemId = item.id;
                                    final nx = (item.positionX + details.delta.dx / w).clamp(0.02, 0.72);
                                    final ny = (item.positionY + details.delta.dy / h).clamp(0.02, 0.74);
                                    _items = _items
                                        .map((e) => e.id == item.id
                                            ? e.copyWith(positionX: nx, positionY: ny)
                                            : e)
                                        .toList();
                                  });
                                },
                                child: Transform.rotate(
                                  angle: item.rotationDeg * 3.14159 / 180,
                                  child: Transform.scale(
                                    scale: item.scale,
                                    child: Container(
                                      width: 112,
                                      height: 112,
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: cs.surface.withValues(alpha: 0.72),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: _selectedItemId == item.id
                                              ? cs.primary
                                              : cs.outline.withValues(alpha: 0.5),
                                          width: _selectedItemId == item.id ? 2 : 1,
                                        ),
                                      ),
                                      child: GarmentImage(garment: item.garment!),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (selected != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _swapItem(selected),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(l10n.swapPiece),
                  ),
                  IconButton(
                    tooltip: 'Scale Down',
                    icon: const Icon(Icons.zoom_out_rounded),
                    onPressed: () => setState(() {
                      _items = _items
                          .map((e) => e.id == selected.id
                              ? e.copyWith(scale: (e.scale - 0.1).clamp(0.6, 1.8))
                              : e)
                          .toList();
                    }),
                  ),
                  IconButton(
                    tooltip: 'Scale Up',
                    icon: const Icon(Icons.zoom_in_rounded),
                    onPressed: () => setState(() {
                      _items = _items
                          .map((e) => e.id == selected.id
                              ? e.copyWith(scale: (e.scale + 0.1).clamp(0.6, 1.8))
                              : e)
                          .toList();
                    }),
                  ),
                  IconButton(
                    tooltip: 'Rotate',
                    icon: const Icon(Icons.rotate_right_rounded),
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

class _MannequinSilhouettePainter extends CustomPainter {
  final Color color;
  _MannequinSilhouettePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final cx = size.width / 2;
    // Neck & dressmaker's form torso + center plumb line
    final path = Path()
      ..moveTo(cx - 18, size.height * 0.12)
      ..lineTo(cx + 18, size.height * 0.12)
      ..lineTo(cx + 76, size.height * 0.22)
      ..lineTo(cx + 52, size.height * 0.44)
      ..lineTo(cx + 68, size.height * 0.72)
      ..lineTo(cx - 68, size.height * 0.72)
      ..lineTo(cx - 52, size.height * 0.44)
      ..lineTo(cx - 76, size.height * 0.22)
      ..close();

    canvas.drawPath(path, paint);
    canvas.drawLine(Offset(cx, size.height * 0.08), Offset(cx, size.height * 0.88), paint);
  }

  @override
  bool shouldRepaint(covariant _MannequinSilhouettePainter old) => old.color != color;
}
