import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ProcessedGarmentPhoto {
  final File file;
  final String dominantColorHex;
  final String dominantColorName;
  final bool backgroundRemoved;

  const ProcessedGarmentPhoto({
    required this.file,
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

    final outPath = p.join(
      garmentsDir.path,
      'garment_${DateTime.now().millisecondsSinceEpoch}.png',
    );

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
        // Gracefully fall back to normalized original image if ML Kit is unavailable.
      } finally {
        await segmenter?.close();
      }
    }

    final finalBytes = cutOutPngBytes ?? await _normalizeMaxDimension(await sourceFile.readAsBytes());
    final outFile = File(outPath);
    await outFile.writeAsBytes(finalBytes, flush: true);

    final (hex, name) = _extractDominantColor(finalBytes);
    return ProcessedGarmentPhoto(
      file: outFile,
      dominantColorHex: hex,
      dominantColorName: name,
      backgroundRemoved: removed,
    );
  }

  Future<Uint8List?> _decodeOrNormalizePng(Uint8List rawBytes) async {
    final decoded = img.decodeImage(rawBytes);
    if (decoded != null) {
      final resized = decoded.width > 1200 || decoded.height > 1200
          ? img.copyResize(decoded, width: decoded.width >= decoded.height ? 1200 : null, height: decoded.height > decoded.width ? 1200 : null)
          : decoded;
      return Uint8List.fromList(img.encodePng(resized));
    }

    // Some ML Kit Android builds return raw RGBA or Bitmap bytes via ui.Codec fallback.
    try {
      final codec = await ui.instantiateImageCodec(rawBytes);
      final frame = await codec.getNextFrame();
      final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _normalizeMaxDimension(Uint8List rawBytes) async {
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
    if (decoded == null) return ('#163621', 'Forest Green');

    final small = img.copyResize(decoded, width: 48, height: 48);
    int rSum = 0, gSum = 0, bSum = 0, count = 0;

    for (final pixel in small) {
      if (pixel.a < 180) continue; // ignore transparent background
      rSum += pixel.r.toInt();
      gSum += pixel.g.toInt();
      bSum += pixel.b.toInt();
      count++;
    }

    if (count == 0) return ('#163621', 'Forest Green');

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
    if (minC > 205) return 'Cream White';
    if ((maxC - minC) < 25) return maxC > 135 ? 'Light Grey' : 'Charcoal';
    if (g >= r && g >= b) return 'Olive Green';
    if (b >= r && b >= g) return b > 140 ? 'Denim Blue' : 'Navy';
    if (r > g + 35 && g > b + 20) return 'Warm Tan';
    if (r > g && r > b) return 'Terracotta';
    return 'Neutral';
  }
}
