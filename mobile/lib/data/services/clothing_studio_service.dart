import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:taqm_mobile/data/services/background_removal_service.dart';

class StudioCancellationException implements Exception {
  const StudioCancellationException();
}

class StudioCancellationToken {
  bool _canceled = false;
  bool get isCanceled => _canceled;
  void cancel() => _canceled = true;

  void throwIfCanceled() {
    if (_canceled) throw const StudioCancellationException();
  }
}

enum StudioStage {
  loadingOriginal,
  isolatingSubject,
  enhancingQuality,
  centeringPng,
  savingResult,
}

class StudioDraftResult {
  final String originalCopyPath;
  final String studioPngPath;
  final bool backgroundRemoved;
  final String dominantColorHex;
  final String dominantColorName;
  final String enhancementMethod;
  final int width;
  final int height;

  const StudioDraftResult({
    required this.originalCopyPath,
    required this.studioPngPath,
    required this.backgroundRemoved,
    required this.dominantColorHex,
    required this.dominantColorName,
    required this.enhancementMethod,
    required this.width,
    required this.height,
  });
}

/// Free, on-device Clothing Photo Studio pipeline:
/// 1) Never modifies or overwrites the original source image.
/// 2) Isolates foreground garment subject via ML Kit Subject Segmentation on mobile.
/// 3) Enhances lighting/exposure/contrast and fabric crispness while preserving original garment hues & details.
/// 4) Centers onto a clean transparent high-res PNG canvas.
class ClothingStudioService {
  Future<Directory> _resolveStudioDir({Directory? overrideDirectory}) async {
    if (overrideDirectory != null) {
      if (!await overrideDirectory.exists()) {
        await overrideDirectory.create(recursive: true);
      }
      return overrideDirectory;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final studioDir = Directory(p.join(appDir.path, 'studio'));
    if (!await studioDir.exists()) {
      await studioDir.create(recursive: true);
    }
    return studioDir;
  }

  Future<StudioDraftResult> processPhoto({
    required File sourceFile,
    StudioCancellationToken? cancelToken,
    void Function(StudioStage stage)? onStage,
    Directory? outputDirectoryOverride,
    bool skipMlKitForTest = false,
  }) async {
    cancelToken?.throwIfCanceled();
    onStage?.call(StudioStage.loadingOriginal);

    final rawBytes = await sourceFile.readAsBytes();
    cancelToken?.throwIfCanceled();

    final studioDir = await _resolveStudioDir(overrideDirectory: outputDirectoryOverride);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final originalCopyPath = p.join(studioDir.path, 'studio_${stamp}_original.jpg');
    final studioPngPath = p.join(studioDir.path, 'studio_${stamp}_cutout.png');

    final normalizedOrig = await compute(_normalizeOriginalJpegIsolate, rawBytes);
    cancelToken?.throwIfCanceled();
    await File(originalCopyPath).writeAsBytes(normalizedOrig, flush: true);

    onStage?.call(StudioStage.isolatingSubject);
    Uint8List? cutoutBytes;
    bool bgRemoved = false;

    if (!skipMlKitForTest && !kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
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
        final segResult = await segmenter.processImage(inputImage);
        cancelToken?.throwIfCanceled();
        final fg = segResult.foregroundBitmap;
        if (fg != null && fg.isNotEmpty) {
          cutoutBytes = fg;
          bgRemoved = true;
        }
      } catch (e) {
        if (e is StudioCancellationException) rethrow;
        // Fallback smoothly if ML Kit model hasn't downloaded yet or fails on platform.
      } finally {
        await segmenter?.close();
      }
    }

    cancelToken?.throwIfCanceled();
    onStage?.call(StudioStage.enhancingQuality);

    final enhanced = await compute(
      _enhanceStudioImageIsolate,
      _StudioEnhancementArgs(
        bytes: cutoutBytes ?? rawBytes,
        hasAlphaCutout: bgRemoved,
      ),
    );
    cancelToken?.throwIfCanceled();

    onStage?.call(StudioStage.savingResult);
    await File(studioPngPath).writeAsBytes(enhanced.pngBytes, flush: true);
    cancelToken?.throwIfCanceled();

    return StudioDraftResult(
      originalCopyPath: originalCopyPath,
      studioPngPath: studioPngPath,
      backgroundRemoved: enhanced.hasTransparentBackground || bgRemoved,
      dominantColorHex: enhanced.dominantColorHex,
      dominantColorName: enhanced.dominantColorName,
      enhancementMethod: bgRemoved ? 'on_device_mlkit_studio' : 'on_device_studio_enhance',
      width: enhanced.width,
      height: enhanced.height,
    );
  }

  /// Exposed pure enhancement pipeline so tests can verify quality normalization,
  /// transparency preservation, centering, and PNG encoding cleanly without ML Kit.
  static _StudioEnhancedOutput _enhanceStudioImageIsolate(_StudioEnhancementArgs args) {
    final decoded = img.decodeImage(args.bytes);
    if (decoded == null) {
      throw StateError('Unable to decode studio clothing image.');
    }

    final oriented = img.bakeOrientation(decoded);
    final rgba = oriented.numChannels == 4
        ? oriented
        : oriented.convert(numChannels: 4, alpha: 255);

    // Trim excess transparent margins when foreground mask is present
    final cropped = BackgroundRemovalService.trimTransparentBorders(rgba);

    // Resize preserving aspect ratio to crisp studio max resolution (1200px)
    final scaled = (cropped.width > 1200 || cropped.height > 1200)
        ? img.copyResize(
            cropped,
            width: cropped.width >= cropped.height ? 1200 : null,
            height: cropped.height > cropped.width ? 1200 : null,
            interpolation: img.Interpolation.cubic,
          )
        : cropped;

    // 1. Hue-preserving auto-exposure & gentle shadow lift strictly on garment pixels
    _applyHuePreservingExposureAndClarity(scaled);

    // 2. Center cleanly on a balanced transparent PNG studio frame with 6% padding
    final padX = math.max(12, (scaled.width * 0.06).round());
    final padY = math.max(12, (scaled.height * 0.06).round());
    final canvasW = scaled.width + padX * 2;
    final canvasH = scaled.height + padY * 2;
    final canvas = img.Image(width: canvasW, height: canvasH, numChannels: 4);
    img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));
    img.compositeImage(canvas, scaled, dstX: padX, dstY: padY);

    final hasAlphaBg = _hasMeaningfulTransparency(canvas);
    final (hex, colorName) = _computeDominantForegroundColor(canvas);
    final pngBytes = Uint8List.fromList(img.encodePng(canvas));

    return _StudioEnhancedOutput(
      pngBytes: pngBytes,
      hasTransparentBackground: hasAlphaBg,
      dominantColorHex: hex,
      dominantColorName: colorName,
      width: canvas.width,
      height: canvas.height,
    );
  }

  static void _applyHuePreservingExposureAndClarity(img.Image image) {
    final hist = List<int>.filled(256, 0);
    var totalFg = 0;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        if (px.a <= 20) continue;
        final lum = ((0.299 * px.r) + (0.587 * px.g) + (0.114 * px.b)).round().clamp(0, 255);
        hist[lum]++;
        totalFg++;
      }
    }

    if (totalFg < 16) return;

    // Find conservative 3rd and 97th luminance percentiles to fix underexposed photos without clipping whites/logos
    final lowTarget = (totalFg * 0.03).round();
    final highTarget = (totalFg * 0.97).round();
    var accum = 0;
    var pLow = 0;
    var pHigh = 255;

    for (var i = 0; i < 256; i++) {
      accum += hist[i];
      if (accum >= lowTarget && pLow == 0) {
        pLow = i;
      }
      if (accum >= highTarget) {
        pHigh = i;
        break;
      }
    }

    // Clamp stretch gently so dark black hoodies remain black and white shirts don't blow out
    final minAnchor = math.min(pLow, 28);
    final maxAnchor = math.max(pHigh, 215);
    final span = math.max(60, maxAnchor - minAnchor);
    final stretchRatio = (232.0 / span).clamp(0.95, 1.28);

    // Clone source RGB values cleanly for crispness pass
    final srcLuma = Float32List(image.width * image.height);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        srcLuma[y * image.width + x] = (0.299 * px.r) + (0.587 * px.g) + (0.114 * px.b);
      }
    }

    const sharpenAmount = 0.26;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        if (px.a <= 14) continue;

        final r = px.r.toDouble();
        final g = px.g.toDouble();
        final b = px.b.toDouble();
        final lum = math.max(1.0, (0.299 * r) + (0.587 * g) + (0.114 * b));

        // Proportional gain keeps original color saturation & logo hues faithful
        final targetLum = (((lum - minAnchor) * stretchRatio) + (minAnchor * 0.5)).clamp(0.0, 252.0);
        final gain = (targetLum / lum).clamp(0.88, 1.32);

        // Mild local luminance sharpness to enhance fabric texture, buttons, and seams
        var sharpDelta = 0.0;
        if (x > 0 && x < image.width - 1 && y > 0 && y < image.height - 1) {
          final center = srcLuma[y * image.width + x];
          final neighbors = (srcLuma[y * image.width + (x - 1)] +
                  srcLuma[y * image.width + (x + 1)] +
                  srcLuma[(y - 1) * image.width + x] +
                  srcLuma[(y + 1) * image.width + x]) *
              0.25;
          sharpDelta = (center - neighbors) * sharpenAmount;
        }

        final nr = (r * gain + sharpDelta).round().clamp(0, 255);
        final ng = (g * gain + sharpDelta).round().clamp(0, 255);
        final nb = (b * gain + sharpDelta).round().clamp(0, 255);
        image.setPixelRgba(x, y, nr, ng, nb, px.a.toInt());
      }
    }
  }

  static bool _hasMeaningfulTransparency(img.Image image) {
    var transparent = 0;
    var sampled = 0;
    final stepX = math.max(1, image.width ~/ 32);
    final stepY = math.max(1, image.height ~/ 32);
    for (var y = 0; y < image.height; y += stepY) {
      for (var x = 0; x < image.width; x += stepX) {
        sampled++;
        if (image.getPixel(x, y).a < 30) transparent++;
      }
    }
    return sampled > 0 && (transparent / sampled) > 0.04;
  }

  static (String, String) _computeDominantForegroundColor(img.Image image) {
    final small = img.copyResize(image, width: 40, height: 40);
    var rSum = 0, gSum = 0, bSum = 0, count = 0;
    for (final px in small) {
      if (px.a < 180) continue;
      rSum += px.r.toInt();
      gSum += px.g.toInt();
      bSum += px.b.toInt();
      count++;
    }
    if (count == 0) return ('#30343B', 'Charcoal');
    final r = (rSum / count).round().clamp(0, 255);
    final g = (gSum / count).round().clamp(0, 255);
    final b = (bSum / count).round().clamp(0, 255);
    final hex = '#'
        '${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();

    final maxC = [r, g, b].reduce(math.max);
    final minC = [r, g, b].reduce(math.min);
    final name = maxC < 55
        ? 'Black'
        : minC > 205
            ? 'Off-White'
            : (maxC - minC) < 25
                ? (maxC > 135 ? 'Stone Grey' : 'Charcoal')
                : (g >= r && g >= b)
                    ? 'Olive'
                    : (b >= r && b >= g)
                        ? (b > 140 ? 'Soft Blue' : 'Navy')
                        : (r > g + 35 && g > b + 20)
                            ? 'Warm Tan'
                            : 'Terracotta';
    return (hex, name);
  }
}

Uint8List _normalizeOriginalJpegIsolate(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return rawBytes;
  final oriented = img.bakeOrientation(decoded);
  final resized = (oriented.width > 1400 || oriented.height > 1400)
      ? img.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? 1400 : null,
          height: oriented.height > oriented.width ? 1400 : null,
        )
      : oriented;
  return Uint8List.fromList(img.encodeJpg(resized, quality: 92));
}

class _StudioEnhancementArgs {
  final Uint8List bytes;
  final bool hasAlphaCutout;

  const _StudioEnhancementArgs({
    required this.bytes,
    required this.hasAlphaCutout,
  });
}

class _StudioEnhancedOutput {
  final Uint8List pngBytes;
  final bool hasTransparentBackground;
  final String dominantColorHex;
  final String dominantColorName;
  final int width;
  final int height;

  const _StudioEnhancedOutput({
    required this.pngBytes,
    required this.hasTransparentBackground,
    required this.dominantColorHex,
    required this.dominantColorName,
    required this.width,
    required this.height,
  });
}
