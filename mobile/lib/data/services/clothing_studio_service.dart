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

enum StudioFilterPreset {
  natural,
  studioCrisp,
  warmEditorial,
  coolClean,
  vibrantColor,
  softMatte,
}

enum StudioBackdropPreset {
  transparent,
  pureWhite,
  editorialCream,
  softStone,
}

class StudioDraftResult {
  final String originalCopyPath;
  final String rawCutoutPngPath;
  final String studioPngPath;
  final bool backgroundRemoved;
  final String dominantColorHex;
  final String dominantColorName;
  final String enhancementMethod;
  final StudioFilterPreset filterPreset;
  final StudioBackdropPreset backdropPreset;
  final bool includeShadow;
  final int width;
  final int height;

  const StudioDraftResult({
    required this.originalCopyPath,
    required this.rawCutoutPngPath,
    required this.studioPngPath,
    required this.backgroundRemoved,
    required this.dominantColorHex,
    required this.dominantColorName,
    required this.enhancementMethod,
    this.filterPreset = StudioFilterPreset.studioCrisp,
    this.backdropPreset = StudioBackdropPreset.transparent,
    this.includeShadow = true,
    required this.width,
    required this.height,
  });

  StudioDraftResult copyWith({
    String? studioPngPath,
    String? enhancementMethod,
    StudioFilterPreset? filterPreset,
    StudioBackdropPreset? backdropPreset,
    bool? includeShadow,
    int? width,
    int? height,
  }) =>
      StudioDraftResult(
        originalCopyPath: originalCopyPath,
        rawCutoutPngPath: rawCutoutPngPath,
        studioPngPath: studioPngPath ?? this.studioPngPath,
        backgroundRemoved: backgroundRemoved,
        dominantColorHex: dominantColorHex,
        dominantColorName: dominantColorName,
        enhancementMethod: enhancementMethod ?? this.enhancementMethod,
        filterPreset: filterPreset ?? this.filterPreset,
        backdropPreset: backdropPreset ?? this.backdropPreset,
        includeShadow: includeShadow ?? this.includeShadow,
        width: width ?? this.width,
        height: height ?? this.height,
      );
}

/// Free, on-device Clothing Photo Studio & Image Composer pipeline:
/// 1) Never modifies or overwrites the original source image.
/// 2) Isolates foreground garment subject via ML Kit Subject Segmentation on mobile.
/// 3) Applies hue-preserving lighting/clarity + live studio filter presets strictly to the garment.
/// 4) Composes transparent cutouts with optional soft contact shadows & studio backdrops into high-res PNG.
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
    StudioFilterPreset filterPreset = StudioFilterPreset.studioCrisp,
    StudioBackdropPreset backdropPreset = StudioBackdropPreset.transparent,
    bool includeShadow = true,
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
    final rawCutoutPath = p.join(studioDir.path, 'studio_${stamp}_rawcutout.png');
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
      } finally {
        await segmenter?.close();
      }
    }

    cancelToken?.throwIfCanceled();
    onStage?.call(StudioStage.enhancingQuality);

    // Prepare lossless trimmed cutout first so live composer filters never degrade source quality
    final preparedCutout = await compute(
      _prepareRawCutoutIsolate,
      _PrepareCutoutArgs(bytes: cutoutBytes ?? rawBytes),
    );
    cancelToken?.throwIfCanceled();
    await File(rawCutoutPath).writeAsBytes(preparedCutout.rawCutoutPng, flush: true);

    final composed = await compute(
      _composeStudioCutoutIsolate,
      _ComposeCutoutArgs(
        rawCutoutPngBytes: preparedCutout.rawCutoutPng,
        filterPreset: filterPreset,
        backdropPreset: backdropPreset,
        includeShadow: includeShadow,
      ),
    );
    cancelToken?.throwIfCanceled();

    onStage?.call(StudioStage.savingResult);
    await File(studioPngPath).writeAsBytes(composed.pngBytes, flush: true);
    cancelToken?.throwIfCanceled();

    return StudioDraftResult(
      originalCopyPath: originalCopyPath,
      rawCutoutPngPath: rawCutoutPath,
      studioPngPath: studioPngPath,
      backgroundRemoved: preparedCutout.hasTransparentBackground || bgRemoved,
      dominantColorHex: preparedCutout.dominantColorHex,
      dominantColorName: preparedCutout.dominantColorName,
      enhancementMethod: bgRemoved ? 'on_device_mlkit_composer' : 'on_device_studio_composer',
      filterPreset: filterPreset,
      backdropPreset: backdropPreset,
      includeShadow: includeShadow,
      width: composed.width,
      height: composed.height,
    );
  }

  /// Re-applies studio filter preset, backdrop, or contact shadow cleanly from rawCutoutPngPath.
  Future<StudioDraftResult> recompose({
    required StudioDraftResult current,
    required StudioFilterPreset filterPreset,
    required StudioBackdropPreset backdropPreset,
    required bool includeShadow,
    Directory? outputDirectoryOverride,
  }) async {
    final cutoutFile = File(current.rawCutoutPngPath);
    final rawCutoutBytes = await cutoutFile.readAsBytes();
    final composed = await compute(
      _composeStudioCutoutIsolate,
      _ComposeCutoutArgs(
        rawCutoutPngBytes: rawCutoutBytes,
        filterPreset: filterPreset,
        backdropPreset: backdropPreset,
        includeShadow: includeShadow,
      ),
    );

    final studioDir = await _resolveStudioDir(overrideDirectory: outputDirectoryOverride);
    final outPath = p.join(studioDir.path, 'studio_${DateTime.now().microsecondsSinceEpoch}_composed.png');
    await File(outPath).writeAsBytes(composed.pngBytes, flush: true);

    return current.copyWith(
      studioPngPath: outPath,
      filterPreset: filterPreset,
      backdropPreset: backdropPreset,
      includeShadow: includeShadow,
      width: composed.width,
      height: composed.height,
    );
  }

  static _PreparedCutoutOutput _prepareRawCutoutIsolate(_PrepareCutoutArgs args) {
    final decoded = img.decodeImage(args.bytes);
    if (decoded == null) {
      throw StateError('Unable to decode studio clothing image.');
    }

    final oriented = img.bakeOrientation(decoded);
    final rgba = oriented.numChannels == 4
        ? oriented
        : oriented.convert(numChannels: 4, alpha: 255);

    final cropped = BackgroundRemovalService.trimTransparentBorders(rgba);
    final scaled = (cropped.width > 1200 || cropped.height > 1200)
        ? img.copyResize(
            cropped,
            width: cropped.width >= cropped.height ? 1200 : null,
            height: cropped.height > cropped.width ? 1200 : null,
            interpolation: img.Interpolation.cubic,
          )
        : cropped;

    final hasAlphaBg = _hasMeaningfulTransparency(scaled);
    final (hex, colorName) = _computeDominantForegroundColor(scaled);
    return _PreparedCutoutOutput(
      rawCutoutPng: Uint8List.fromList(img.encodePng(scaled)),
      hasTransparentBackground: hasAlphaBg,
      dominantColorHex: hex,
      dominantColorName: colorName,
    );
  }

  static _ComposedStudioOutput _composeStudioCutoutIsolate(_ComposeCutoutArgs args) {
    final cutout = img.decodePng(args.rawCutoutPngBytes);
    if (cutout == null) {
      throw StateError('Unable to decode studio cutout PNG.');
    }

    final fg = cutout.clone();
    _applyFilterPresetToForeground(fg, args.filterPreset);

    final padX = math.max(16, (fg.width * 0.08).round());
    final padY = math.max(16, (fg.height * 0.08).round());
    final canvasW = fg.width + padX * 2;
    final canvasH = fg.height + padY * 2;

    final canvas = img.Image(width: canvasW, height: canvasH, numChannels: 4);
    final bgColor = switch (args.backdropPreset) {
      StudioBackdropPreset.transparent => img.ColorRgba8(0, 0, 0, 0),
      StudioBackdropPreset.pureWhite => img.ColorRgba8(255, 255, 255, 255),
      StudioBackdropPreset.editorialCream => img.ColorRgba8(245, 244, 240, 255),
      StudioBackdropPreset.softStone => img.ColorRgba8(234, 232, 227, 255),
    };
    img.fill(canvas, color: bgColor);

    if (args.includeShadow) {
      // Soft contact shadow directly derived from garment alpha silhouette
      final shadowLayer = img.Image(width: canvasW, height: canvasH, numChannels: 4);
      img.fill(shadowLayer, color: img.ColorRgba8(0, 0, 0, 0));
      final offX = math.max(3, (fg.width * 0.012).round());
      final offY = math.max(6, (fg.height * 0.022).round());
      for (var y = 0; y < fg.height; y++) {
        for (var x = 0; x < fg.width; x++) {
          final a = fg.getPixel(x, y).a;
          if (a <= 20) continue;
          final dx = x + padX + offX;
          final dy = y + padY + offY;
          if (dx >= 0 && dx < canvasW && dy >= 0 && dy < canvasH) {
            final shadowAlpha = ((a / 255.0) * 46).round().clamp(0, 52);
            shadowLayer.setPixelRgba(dx, dy, 24, 26, 30, shadowAlpha);
          }
        }
      }
      final blurredShadow = img.gaussianBlur(shadowLayer, radius: 10);
      img.compositeImage(canvas, blurredShadow);
    }

    img.compositeImage(canvas, fg, dstX: padX, dstY: padY);

    return _ComposedStudioOutput(
      pngBytes: Uint8List.fromList(img.encodePng(canvas)),
      width: canvas.width,
      height: canvas.height,
    );
  }

  static void _applyFilterPresetToForeground(img.Image image, StudioFilterPreset preset) {
    if (preset == StudioFilterPreset.studioCrisp || preset == StudioFilterPreset.vibrantColor) {
      _applyHuePreservingExposureAndClarity(
        image,
        sharpenAmount: preset == StudioFilterPreset.studioCrisp ? 0.28 : 0.22,
        satBoost: preset == StudioFilterPreset.vibrantColor ? 1.18 : 1.04,
      );
      return;
    }

    if (preset == StudioFilterPreset.natural) return;

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        if (px.a <= 14) continue;
        var r = px.r.toDouble();
        var g = px.g.toDouble();
        var b = px.b.toDouble();

        switch (preset) {
          case StudioFilterPreset.warmEditorial:
            r = (r * 1.05 + 6).clamp(0, 255);
            g = (g * 1.02 + 2).clamp(0, 255);
            b = (b * 0.94).clamp(0, 255);
            break;
          case StudioFilterPreset.coolClean:
            r = (r * 0.96).clamp(0, 255);
            g = (g * 1.01 + 2).clamp(0, 255);
            b = (b * 1.07 + 6).clamp(0, 255);
            break;
          case StudioFilterPreset.softMatte:
            r = (r * 0.92 + 16).clamp(0, 255);
            g = (g * 0.92 + 16).clamp(0, 255);
            b = (b * 0.92 + 18).clamp(0, 255);
            break;
          case StudioFilterPreset.natural:
          case StudioFilterPreset.studioCrisp:
          case StudioFilterPreset.vibrantColor:
            break;
        }
        image.setPixelRgba(x, y, r.round(), g.round(), b.round(), px.a.toInt());
      }
    }
  }

  static void _applyHuePreservingExposureAndClarity(
    img.Image image, {
    double sharpenAmount = 0.26,
    double satBoost = 1.0,
  }) {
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

    final lowTarget = (totalFg * 0.03).round();
    final highTarget = (totalFg * 0.97).round();
    var accum = 0;
    var pLow = 0;
    var pHigh = 255;

    for (var i = 0; i < 256; i++) {
      accum += hist[i];
      if (accum >= lowTarget && pLow == 0) pLow = i;
      if (accum >= highTarget) {
        pHigh = i;
        break;
      }
    }

    final minAnchor = math.min(pLow, 28);
    final maxAnchor = math.max(pHigh, 215);
    final span = math.max(60, maxAnchor - minAnchor);
    final stretchRatio = (232.0 / span).clamp(0.95, 1.28);

    final srcLuma = Float32List(image.width * image.height);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        srcLuma[y * image.width + x] = (0.299 * px.r) + (0.587 * px.g) + (0.114 * px.b);
      }
    }

    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final px = image.getPixel(x, y);
        if (px.a <= 14) continue;

        final r = px.r.toDouble();
        final g = px.g.toDouble();
        final b = px.b.toDouble();
        final lum = math.max(1.0, (0.299 * r) + (0.587 * g) + (0.114 * b));

        final targetLum = (((lum - minAnchor) * stretchRatio) + (minAnchor * 0.5)).clamp(0.0, 252.0);
        final gain = (targetLum / lum).clamp(0.88, 1.32);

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

        var nr = (r * gain + sharpDelta);
        var ng = (g * gain + sharpDelta);
        var nb = (b * gain + sharpDelta);

        if (satBoost != 1.0) {
          final gray = 0.299 * nr + 0.587 * ng + 0.114 * nb;
          nr = gray + (nr - gray) * satBoost;
          ng = gray + (ng - gray) * satBoost;
          nb = gray + (nb - gray) * satBoost;
        }

        image.setPixelRgba(
          x,
          y,
          nr.round().clamp(0, 255),
          ng.round().clamp(0, 255),
          nb.round().clamp(0, 255),
          px.a.toInt(),
        );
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

class _PrepareCutoutArgs {
  final Uint8List bytes;
  const _PrepareCutoutArgs({required this.bytes});
}

class _PreparedCutoutOutput {
  final Uint8List rawCutoutPng;
  final bool hasTransparentBackground;
  final String dominantColorHex;
  final String dominantColorName;

  const _PreparedCutoutOutput({
    required this.rawCutoutPng,
    required this.hasTransparentBackground,
    required this.dominantColorHex,
    required this.dominantColorName,
  });
}

class _ComposeCutoutArgs {
  final Uint8List rawCutoutPngBytes;
  final StudioFilterPreset filterPreset;
  final StudioBackdropPreset backdropPreset;
  final bool includeShadow;

  const _ComposeCutoutArgs({
    required this.rawCutoutPngBytes,
    required this.filterPreset,
    required this.backdropPreset,
    required this.includeShadow,
  });
}

class _ComposedStudioOutput {
  final Uint8List pngBytes;
  final int width;
  final int height;

  const _ComposedStudioOutput({
    required this.pngBytes,
    required this.width,
    required this.height,
  });
}
