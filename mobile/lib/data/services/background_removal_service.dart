import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ProcessedGarmentPhoto {
  final File file; // Background-removed transparent PNG (stored permanently)
  final File originalFile; // Cleaned original copy (stored permanently)
  final String dominantColorHex;
  final String dominantColorName;
  final bool backgroundRemoved;

  const ProcessedGarmentPhoto({
    required this.file,
    required this.originalFile,
    required this.dominantColorHex,
    required this.dominantColorName,
    required this.backgroundRemoved,
  });
}

class BackgroundRemovalService {
  Future<ProcessedGarmentPhoto> processGarmentPhoto(File sourceFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final garmentsDir = Directory(p.join(appDir.path, 'garments'));
    if (!await garmentsDir.exists()) {
      await garmentsDir.create(recursive: true);
    }

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final originalOutPath = p.join(garmentsDir.path, 'garment_${stamp}_orig.jpg');
    final processedOutPath = p.join(garmentsDir.path, 'garment_${stamp}_proc.png');

    final rawBytes = await sourceFile.readAsBytes();
    final normalizedOrigBytes = await _normalizeOriginalJpeg(rawBytes);
    final originalOutFile = File(originalOutPath);
    await originalOutFile.writeAsBytes(normalizedOrigBytes, flush: true);

    Uint8List? cutOutPngBytes;
    bool removed = false;

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      SubjectSegmenter? segmenter;
      try {
        segmenter = SubjectSegmenter(
          options: SubjectSegmenterOptions(
            enableForegroundBitmap: true,
            enableForegroundConfidenceMask: false,
            enableMultipleSubjects: SubjectResultOptions(
              enableConfidenceMask: false,
              enableSubjectBitmap: false,
            ),
          ),
        );

        final inputImage = InputImage.fromFile(sourceFile);
        final result = await segmenter.processImage(inputImage);
        final fgBytes = result.foregroundBitmap;
        if (fgBytes != null && fgBytes.isNotEmpty) {
          cutOutPngBytes = await _decodeOrNormalizePng(fgBytes);
          removed = cutOutPngBytes != null;
        }
      } catch (_) {
        // Gracefully fall back to normalized PNG if ML Kit segmentation is unavailable.
      } finally {
        await segmenter?.close();
      }
    }

    final finalBytes = cutOutPngBytes ?? await _normalizeMaxDimensionPng(rawBytes);
    final outFile = File(processedOutPath);
    await outFile.writeAsBytes(finalBytes, flush: true);

    final (hex, name) = _extractDominantColor(finalBytes);
    return ProcessedGarmentPhoto(
      file: outFile,
      originalFile: originalOutFile,
      dominantColorHex: hex,
      dominantColorName: name,
      backgroundRemoved: removed,
    );
  }

  Future<Uint8List> _normalizeOriginalJpeg(Uint8List rawBytes) async {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return rawBytes;
    final oriented = img.bakeOrientation(decoded);
    final resized = oriented.width > 1200 || oriented.height > 1200
        ? img.copyResize(
            oriented,
            width: oriented.width >= oriented.height ? 1200 : null,
            height: oriented.height > oriented.width ? 1200 : null,
          )
        : oriented;
    return Uint8List.fromList(img.encodeJpg(resized, quality: 88));
  }

  Future<Uint8List?> _decodeOrNormalizePng(Uint8List rawBytes) async {
    final decoded = img.decodeImage(rawBytes);
    if (decoded != null) {
      final trimmed = trimTransparentBorders(decoded);
      final resized = trimmed.width > 1200 || trimmed.height > 1200
          ? img.copyResize(
              trimmed,
              width: trimmed.width >= trimmed.height ? 1200 : null,
              height: trimmed.height > trimmed.width ? 1200 : null,
            )
          : trimmed;
      return Uint8List.fromList(img.encodePng(resized));
    }

    try {
      final codec = await ui.instantiateImageCodec(rawBytes);
      final frame = await codec.getNextFrame();
      final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      final fallbackBytes = byteData?.buffer.asUint8List();
      if (fallbackBytes == null) return null;
      final fallbackImg = img.decodeImage(fallbackBytes);
      if (fallbackImg == null) return fallbackBytes;
      return Uint8List.fromList(img.encodePng(trimTransparentBorders(fallbackImg)));
    } catch (_) {
      return null;
    }
  }

  /// Crops away excess empty transparent margin around an ML Kit cutout so pieces
  /// fill their natural bounds and layer edge-to-edge cleanly in flat-lay outfits.
  static img.Image trimTransparentBorders(img.Image source, {int alphaThreshold = 14}) {
    var minX = source.width;
    var minY = source.height;
    var maxX = -1;
    var maxY = -1;

    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        if (source.getPixel(x, y).a > alphaThreshold) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (maxX < minX || maxY < minY) return source;

    const pad = 6;
    final cropX = (minX - pad).clamp(0, source.width - 1);
    final cropY = (minY - pad).clamp(0, source.height - 1);
    final cropRight = (maxX + pad).clamp(0, source.width - 1);
    final cropBottom = (maxY + pad).clamp(0, source.height - 1);

    return img.copyCrop(
      source,
      x: cropX,
      y: cropY,
      width: (cropRight - cropX) + 1,
      height: (cropBottom - cropY) + 1,
    );
  }

  Future<Uint8List> _normalizeMaxDimensionPng(Uint8List rawBytes) async {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return rawBytes;
    final oriented = img.bakeOrientation(decoded);
    final resized = oriented.width > 1200 || oriented.height > 1200
        ? img.copyResize(
            oriented,
            width: oriented.width >= oriented.height ? 1200 : null,
            height: oriented.height > oriented.width ? 1200 : null,
          )
        : oriented;
    return Uint8List.fromList(img.encodePng(resized));
  }

  (String, String) _extractDominantColor(Uint8List pngBytes) {
    final decoded = img.decodeImage(pngBytes);
    if (decoded == null) return ('#8999AC', 'Soft Blue');

    final small = img.copyResize(decoded, width: 48, height: 48);
    int rSum = 0, gSum = 0, bSum = 0, count = 0;

    for (final pixel in small) {
      if (pixel.a < 180) continue; // ignore transparent background
      rSum += pixel.r.toInt();
      gSum += pixel.g.toInt();
      bSum += pixel.b.toInt();
      count++;
    }

    if (count == 0) return ('#30343B', 'Charcoal');

    final r = (rSum / count).round().clamp(0, 255);
    final g = (gSum / count).round().clamp(0, 255);
    final b = (bSum / count).round().clamp(0, 255);

    final hex = '#'
        '${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}'.toUpperCase();

    return (hex, _approximateColorName(r, g, b));
  }

  String _approximateColorName(int r, int g, int b) {
    final maxC = [r, g, b].reduce((a, b) => a > b ? a : b);
    final minC = [r, g, b].reduce((a, b) => a < b ? a : b);
    if (maxC < 55) return 'Black';
    if (minC > 205) return 'Off-White';
    if ((maxC - minC) < 25) return maxC > 135 ? 'Stone Grey' : 'Charcoal';
    if (g >= r && g >= b) return 'Olive';
    if (b >= r && b >= g) return b > 140 ? 'Soft Blue' : 'Navy';
    if (r > g + 35 && g > b + 20) return 'Warm Tan';
    if (r > g && r > b) return 'Terracotta';
    return 'Neutral';
  }
}
