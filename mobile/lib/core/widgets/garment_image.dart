import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

/// Displays a garment image prioritizing the permanent processed transparent PNG URL
/// (cached by CachedNetworkImage across restarts/reinstalls) with persistent local
/// fallback for offline-created pieces. Never relies on OS temporary cache paths.
class GarmentImage extends StatelessWidget {
  final GarmentModel garment;
  final BoxFit fit;
  final double? width;
  final double? height;
  final bool preferFullResolution;
  final bool showOriginal;

  const GarmentImage({
    super.key,
    required this.garment,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
    this.preferFullResolution = false,
    this.showOriginal = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (showOriginal) {
      final origRemote = garment.originalImageUrl ?? '';
      if (origRemote.isNotEmpty && !origRemote.startsWith('/uploads/local/')) {
        return CachedNetworkImage(
          imageUrl: AppConfig.resolveImageUrl(origRemote),
          width: width,
          height: height,
          fit: fit,
          placeholder: (_, _) => _loading(cs),
          errorWidget: (_, _, _) => _localOrPlaceholder(cs, garment.originalImagePath),
        );
      }
      return _localOrPlaceholder(cs, garment.originalImagePath ?? garment.localImagePath);
    }

    // Prefer permanent cloud URL (transparent processed PNG) so images remain available
    // after restarting, logging out/in, or reinstalling the app.
    final remote = preferFullResolution
        ? garment.preferredRemoteImageUrl
        : garment.preferredThumbUrl;

    if (remote.isNotEmpty && !remote.startsWith('/uploads/local/')) {
      return CachedNetworkImage(
        imageUrl: AppConfig.resolveImageUrl(remote),
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, _) => _localOrLoading(cs, garment.localImagePath),
        errorWidget: (_, _, _) => _localOrPlaceholder(cs, garment.localImagePath),
      );
    }

    return _localOrPlaceholder(cs, garment.localImagePath);
  }

  Widget _localOrLoading(ColorScheme cs, String? localPath) {
    if (localPath != null && localPath.isNotEmpty && File(localPath).existsSync()) {
      return Image.file(
        File(localPath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _loading(cs),
      );
    }
    return _loading(cs);
  }

  Widget _localOrPlaceholder(ColorScheme cs, String? localPath) {
    if (localPath != null && localPath.isNotEmpty && File(localPath).existsSync()) {
      return Image.file(
        File(localPath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(cs),
      );
    }
    return _placeholder(cs);
  }

  Widget _loading(ColorScheme cs) => Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
        ),
      );

  Widget _placeholder(ColorScheme cs) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      child: Icon(
        Icons.checkroom_outlined,
        size: 32,
        color: cs.onSurfaceVariant.withValues(alpha: 0.45),
      ),
    );
  }
}
