import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

class GarmentImage extends StatelessWidget {
  final GarmentModel garment;
  final BoxFit fit;
  final double? width;
  final double? height;

  const GarmentImage({
    super.key,
    required this.garment,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final localPath = garment.localImagePath;
    if (localPath != null && localPath.isNotEmpty && File(localPath).existsSync()) {
      return Image.file(
        File(localPath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(cs),
      );
    }

    final remote = garment.thumbnailUrl?.isNotEmpty == true
        ? garment.thumbnailUrl!
        : garment.remoteImageUrl;
    if (remote.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: AppConfig.resolveImageUrl(remote),
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, _) => Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
          ),
        ),
        errorWidget: (_, _, _) => _placeholder(cs),
      );
    }

    return _placeholder(cs);
  }

  Widget _placeholder(ColorScheme cs) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      child: Icon(
        Icons.checkroom_rounded,
        size: 36,
        color: garment.colorValue.withValues(alpha: 0.75),
      ),
    );
  }
}
