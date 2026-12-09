import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;

  ApiException(this.message, {this.statusCode, this.errorCode});

  @override
  String toString() => message;
}

class TokenStorage {
  final FlutterSecureStorage _secure;
  static const _accessKey = 'taqm_access_token';
  static const _refreshKey = 'taqm_refresh_token';
  static const _emailKey = 'taqm_user_email';
  static const _nameKey = 'taqm_user_name';

  TokenStorage([FlutterSecureStorage? secure])
      : _secure = secure ?? const FlutterSecureStorage();

  Future<String?> getAccessToken() => _secure.read(key: _accessKey);
  Future<String?> getRefreshToken() => _secure.read(key: _refreshKey);
  Future<String?> getEmail() => _secure.read(key: _emailKey);
  Future<String?> getDisplayName() => _secure.read(key: _nameKey);

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String email,
    required String displayName,
  }) async {
    await _secure.write(key: _accessKey, value: accessToken);
    await _secure.write(key: _refreshKey, value: refreshToken);
    await _secure.write(key: _emailKey, value: email);
    await _secure.write(key: _nameKey, value: displayName);
  }

  Future<void> clear() => _secure.deleteAll();
}

class TaqmApiClient {
  final Dio dio;
  final TokenStorage tokens;
  bool _isRefreshing = false;

  TaqmApiClient({required this.tokens, Dio? customDio})
      : dio = customDio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 45),
                sendTimeout: const Duration(seconds: 30),
                headers: {'Accept': 'application/json'},
              ),
            ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokens.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          if (err.response?.statusCode == 401 &&
              !_isRefreshing &&
              !err.requestOptions.path.contains('/auth/refresh') &&
              !err.requestOptions.path.contains('/auth/login')) {
            final refresh = await tokens.getRefreshToken();
            if (refresh != null && refresh.isNotEmpty) {
              _isRefreshing = true;
              try {
                final resp = await dio.post<Map<String, dynamic>>(
                  '/auth/refresh',
                  data: {'refreshToken': refresh},
                );
                final data = resp.data!;
                final user = data['user'] as Map<String, dynamic>;
                await tokens.saveSession(
                  accessToken: data['accessToken'] as String,
                  refreshToken: data['refreshToken'] as String,
                  email: user['email'] as String,
                  displayName: user['displayName'] as String,
                );
                err.requestOptions.headers['Authorization'] =
                    'Bearer ${data['accessToken']}';
                final cloned = await dio.fetch(err.requestOptions);
                _isRefreshing = false;
                return handler.resolve(cloned);
              } catch (_) {
                _isRefreshing = false;
                await tokens.clear();
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  ApiException _mapError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'] as String? ?? data['title'] as String?;
      if (detail != null && detail.isNotEmpty) {
        return ApiException(
          detail,
          statusCode: e.response?.statusCode,
          errorCode: data['title'] as String?,
        );
      }
    }
    return ApiException(
      e.message ?? 'Network error',
      statusCode: e.response?.statusCode,
    );
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String displayName,
    required String language,
    String gender = 'Unspecified',
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'email': email,
          'password': password,
          'displayName': displayName,
          'preferredLanguage': language,
          'gender': gender,
        },
      );
      return resp.data!;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      return resp.data!;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> googleSignIn({
    required String idToken,
    required String language,
    String? gender,
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/auth/google',
        data: {
          'idToken': idToken,
          'preferredLanguage': language,
          'gender': ?gender,
        },
      );
      return resp.data!;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    String? displayName,
    String? preferredLanguage,
    String? city,
    double? latitude,
    double? longitude,
    String? gender,
  }) async {
    try {
      final resp = await dio.put<Map<String, dynamic>>(
        '/auth/me',
        data: {
          'displayName': ?displayName,
          'preferredLanguage': ?preferredLanguage,
          'city': ?city,
          'latitude': ?latitude,
          'longitude': ?longitude,
          'gender': ?gender,
        },
      );
      return resp.data!;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await dio.delete('/auth/account');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<({String imageUrl, String thumbnailUrl, String sha256})> uploadGarmentImage(
    File imageFile,
  ) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.last,
        ),
      });
      final resp = await dio.post<Map<String, dynamic>>('/garments/upload', data: form);
      final data = resp.data!;
      return (
        imageUrl: data['imageUrl'] as String,
        thumbnailUrl: (data['thumbnailUrl'] as String?) ?? '',
        sha256: (data['sha256'] as String?) ?? '',
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<
      ({
        String imageUrl,
        String originalImageUrl,
        String processedImageUrl,
        String thumbnailUrl,
        String sha256,
      })> uploadGarmentImagePair({
    required File processedFile,
    File? originalFile,
  }) async {
    try {
      final map = <String, dynamic>{
        'processedFile': await MultipartFile.fromFile(
          processedFile.path,
          filename: processedFile.uri.pathSegments.last,
        ),
      };
      if (originalFile != null && originalFile.existsSync()) {
        map['originalFile'] = await MultipartFile.fromFile(
          originalFile.path,
          filename: originalFile.uri.pathSegments.last,
        );
      }
      final form = FormData.fromMap(map);
      final resp = await dio.post<Map<String, dynamic>>('/garments/upload-pair', data: form);
      final data = resp.data!;
      final proc = (data['processedImageUrl'] as String?) ?? (data['imageUrl'] as String);
      return (
        imageUrl: data['imageUrl'] as String,
        originalImageUrl: (data['originalImageUrl'] as String?) ?? proc,
        processedImageUrl: proc,
        thumbnailUrl: (data['thumbnailUrl'] as String?) ?? '',
        sha256: (data['sha256'] as String?) ?? '',
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<
      ({
        String imageUrl,
        String originalImageUrl,
        String processedImageUrl,
        String thumbnailUrl,
        String sha256,
        String extractionMethod,
        GarmentAnalysisResult? analysis,
      })> extractCleanGarment({
    required File originalFile,
    File? processedFile,
    bool includeAnalysis = true,
  }) async {
    try {
      final map = <String, dynamic>{
        'originalFile': await MultipartFile.fromFile(
          originalFile.path,
          filename: originalFile.uri.pathSegments.last,
        ),
        'includeAnalysis': includeAnalysis.toString(),
      };
      if (processedFile != null && processedFile.existsSync()) {
        map['processedFile'] = await MultipartFile.fromFile(
          processedFile.path,
          filename: processedFile.uri.pathSegments.last,
        );
      }
      final form = FormData.fromMap(map);
      final resp = await dio.post<Map<String, dynamic>>('/garments/extract-clean', data: form);
      final data = resp.data!;
      final proc = (data['processedImageUrl'] as String?) ?? (data['imageUrl'] as String);
      final rawAnalysis = data['analysis'] as Map<String, dynamic>?;
      return (
        imageUrl: data['imageUrl'] as String,
        originalImageUrl: (data['originalImageUrl'] as String?) ?? proc,
        processedImageUrl: proc,
        thumbnailUrl: (data['thumbnailUrl'] as String?) ?? '',
        sha256: (data['sha256'] as String?) ?? '',
        extractionMethod: (data['extractionMethod'] as String?) ?? 'mlkit_cutout',
        analysis: rawAnalysis != null ? GarmentAnalysisResult.fromJson(rawAnalysis) : null,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<GarmentAnalysisResult> analyzeGarmentImage(File imageFile) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.uri.pathSegments.last,
        ),
      });
      final resp = await dio.post<Map<String, dynamic>>('/garments/analyze', data: form);
      return GarmentAnalysisResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<List<({String name, List<String> itemIds, String reason})>> generateOutfits({
    required String occasion,
    String? weatherSummary,
    double? temperatureC,
    String? preferences,
    required String language,
    int count = 1,
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/outfits/generate',
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 16),
        ),
        data: {
          'occasion': occasion,
          'weatherSummary': weatherSummary,
          'temperatureC': temperatureC,
          'preferences': preferences,
          'language': language,
          'count': count,
        },
      );
      final list = (resp.data?['outfits'] as List<dynamic>? ?? []);
      return list.map((raw) {
        final m = raw as Map<String, dynamic>;
        return (
          name: m['name'] as String? ?? 'طقم',
          itemIds: (m['itemIds'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
          reason: m['reason'] as String? ?? '',
        );
      }).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<FitCheckAnalysisResult> analyzeFitCheck({
    required File outfitPhoto,
    required String occasion,
    required String language,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          outfitPhoto.path,
          filename: outfitPhoto.uri.pathSegments.last,
        ),
        'occasion': occasion,
        'language': language,
      });
      final resp = await dio.post<Map<String, dynamic>>('/fit-check/analyze', data: form);
      return FitCheckAnalysisResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<ImproveOutfitResult> improveOutfitFromCloset({
    required String occasion,
    String? fitCheckSummary,
    required List<String> detectedItems,
    required String language,
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/fit-check/improve',
        data: {
          'occasion': occasion,
          'fitCheckSummary': fitCheckSummary,
          'detectedItems': detectedItems,
          'language': language,
        },
      );
      return ImproveOutfitResult.fromJson(resp.data!);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> sync({
    DateTime? lastSyncedAtUtc,
    required List<Map<String, dynamic>> mutations,
  }) async {
    try {
      final resp = await dio.post<Map<String, dynamic>>(
        '/sync',
        data: {
          'lastSyncedAtUtc': lastSyncedAtUtc?.toIso8601String(),
          'mutations': mutations,
        },
      );
      return resp.data!;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }
}
