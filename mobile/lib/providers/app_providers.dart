import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taqm_mobile/core/theme/taqm_theme.dart';
import 'package:taqm_mobile/data/local/app_database.dart';
import 'package:taqm_mobile/data/models/taqm_models.dart';
import 'package:taqm_mobile/data/remote/api_client.dart';
import 'package:taqm_mobile/data/remote/weather_service.dart';
import 'package:taqm_mobile/data/services/background_removal_service.dart';
import 'package:taqm_mobile/data/services/clothing_studio_service.dart';
import 'package:taqm_mobile/data/services/google_auth_helper.dart';
import 'package:taqm_mobile/data/services/sync_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<TaqmApiClient>((ref) {
  return TaqmApiClient(tokens: ref.watch(tokenStorageProvider));
});

final weatherServiceProvider = Provider<WeatherService>((ref) => WeatherService());
final backgroundRemovalProvider = Provider<BackgroundRemovalService>((ref) => BackgroundRemovalService());
final clothingStudioProvider = Provider<ClothingStudioService>((ref) => ClothingStudioService());

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    db: ref.watch(databaseProvider),
    api: ref.watch(apiClientProvider),
    tokens: ref.watch(tokenStorageProvider),
  );
});

final garmentsStreamProvider = StreamProvider<List<GarmentModel>>((ref) {
  return ref.watch(databaseProvider).watchGarments();
});

final outfitsStreamProvider = StreamProvider<List<OutfitModel>>((ref) {
  return ref.watch(databaseProvider).watchOutfits();
});

final wearLogsStreamProvider = StreamProvider<List<WearLogModel>>((ref) {
  return ref.watch(databaseProvider).watchWearLogs();
});

final pendingMutationsCountProvider = StreamProvider<int>((ref) {
  return ref.watch(databaseProvider).watchPendingMutationCount();
});

final studioPhotosStreamProvider = StreamProvider<List<StudioPhotoModel>>((ref) {
  return ref.watch(databaseProvider).watchStudioPhotos();
});

final adaptiveAccentProvider = Provider<Color?>((ref) {
  final garments = ref.watch(garmentsStreamProvider).value;
  if (garments == null || garments.isEmpty) return null;
  return TaqmTheme.computeAdaptiveAccent(garments.map((g) => g.primaryColorHex).toList());
});

final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final initial = await connectivity.checkConnectivity();
  yield initial.any((r) => r != ConnectivityResult.none);
  await for (final results in connectivity.onConnectivityChanged) {
    yield results.any((r) => r != ConnectivityResult.none);
  }
});

enum UserGender {
  unspecified('Unspecified'),
  male('Male'),
  female('Female');

  final String apiValue;
  const UserGender(this.apiValue);

  static UserGender fromApiString(String? val) => switch (val?.trim().toLowerCase()) {
        'male' => UserGender.male,
        'female' => UserGender.female,
        _ => UserGender.unspecified,
      };
}

class AppPreferencesState {
  final Locale locale;
  final ThemeMode themeMode;
  final CityPreset city;
  final UserGender gender;

  const AppPreferencesState({
    required this.locale,
    required this.themeMode,
    required this.city,
    this.gender = UserGender.unspecified,
  });

  AppPreferencesState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    CityPreset? city,
    UserGender? gender,
  }) =>
      AppPreferencesState(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        city: city ?? this.city,
        gender: gender ?? this.gender,
      );
}

class AppPreferencesNotifier extends Notifier<AppPreferencesState> {
  static const _langKey = 'taqm_lang';
  static const _themeKey = 'taqm_theme';
  static const _cityKey = 'taqm_city_en';
  static const _genderKey = 'taqm_gender';

  @override
  AppPreferencesState build() {
    _loadFromPrefs();
    return AppPreferencesState(
      locale: const Locale('ar'),
      themeMode: ThemeMode.system,
      city: WeatherService.presets.first,
    );
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_langKey) ?? 'ar';
    final themeStr = prefs.getString(_themeKey) ?? 'system';
    final cityEn = prefs.getString(_cityKey) ?? 'Cairo';
    final genderStr = prefs.getString(_genderKey);

    final theme = switch (themeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final city = WeatherService.presets.firstWhere(
      (c) => c.nameEn == cityEn,
      orElse: () => WeatherService.presets.first,
    );
    state = AppPreferencesState(
      locale: Locale(lang),
      themeMode: theme,
      city: city,
      gender: UserGender.fromApiString(genderStr),
    );
  }

  Future<void> setLocale(Locale locale) async {
    state = state.copyWith(locale: locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, locale.languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    final val = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    };
    await prefs.setString(_themeKey, val);
  }

  Future<void> toggleDarkMode(Brightness currentBrightness) async {
    final next = currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }

  Future<void> setCity(CityPreset city) async {
    state = state.copyWith(city: city);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city.nameEn);
  }

  Future<void> setGender(UserGender gender, {bool syncRemote = true}) async {
    state = state.copyWith(gender: gender);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_genderKey, gender.apiValue);
    if (syncRemote && ref.read(authProvider).isAuthenticated) {
      unawaited(ref.read(apiClientProvider).updateProfile(gender: gender.apiValue).catchError((_) => <String, dynamic>{}));
    }
  }
}

final preferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferencesState>(AppPreferencesNotifier.new);

class AuthSessionState {
  final bool initialized;
  final bool isAuthenticated;
  final bool isOfflineGuest;
  final String? email;
  final String? displayName;
  final bool isBusy;
  final String? error;

  const AuthSessionState({
    this.initialized = false,
    this.isAuthenticated = false,
    this.isOfflineGuest = false,
    this.email,
    this.displayName,
    this.isBusy = false,
    this.error,
  });

  bool get canEnterApp => isAuthenticated || isOfflineGuest;

  AuthSessionState copyWith({
    bool? initialized,
    bool? isAuthenticated,
    bool? isOfflineGuest,
    String? email,
    String? displayName,
    bool? isBusy,
    String? error,
  }) =>
      AuthSessionState(
        initialized: initialized ?? this.initialized,
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        isOfflineGuest: isOfflineGuest ?? this.isOfflineGuest,
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
        isBusy: isBusy ?? this.isBusy,
        error: error,
      );
}

class AuthNotifier extends Notifier<AuthSessionState> {
  static const _offlineKey = 'taqm_offline_guest';

  @override
  AuthSessionState build() {
    _restoreSession();
    return const AuthSessionState();
  }

  Future<void> _restoreSession() async {
    final tokens = ref.read(tokenStorageProvider);
    final access = await tokens.getAccessToken();
    final email = await tokens.getEmail();
    final name = await tokens.getDisplayName();
    final prefs = await SharedPreferences.getInstance();
    final guest = prefs.getBool(_offlineKey) ?? false;

    state = AuthSessionState(
      initialized: true,
      isAuthenticated: access != null && access.isNotEmpty,
      isOfflineGuest: guest,
      email: email,
      displayName: name,
    );

    if (state.isAuthenticated) {
      unawaited(ref.read(syncServiceProvider).syncNow().catchError((_) => 0));
    }
  }

  Future<void> enterOfflineGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offlineKey, true);
    state = state.copyWith(initialized: true, isOfflineGuest: true, error: null);
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isBusy: true, error: null);
    try {
      final data = await ref.read(apiClientProvider).login(email: email, password: password);
      await _applyAuthPayload(data);
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: '$e');
      return false;
    }
  }

  Future<bool> register(
    String email,
    String password,
    String displayName, {
    UserGender gender = UserGender.unspecified,
  }) async {
    state = state.copyWith(isBusy: true, error: null);
    try {
      final lang = ref.read(preferencesProvider).locale.languageCode;
      final effectiveGender = gender == UserGender.unspecified ? ref.read(preferencesProvider).gender : gender;
      final data = await ref.read(apiClientProvider).register(
            email: email,
            password: password,
            displayName: displayName,
            language: lang,
            gender: effectiveGender.apiValue,
          );
      await _applyAuthPayload(data);
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: '$e');
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    final isAr = ref.read(preferencesProvider).locale.languageCode == 'ar';
    state = state.copyWith(isBusy: true, error: null);
    try {
      final outcome = await GoogleAuthHelper.authenticate(isArabic: isAr);
      if (!outcome.isSuccess) {
        state = state.copyWith(
          isBusy: false,
          error: outcome.canceled ? null : outcome.errorMessage,
        );
        return false;
      }
      final prefsState = ref.read(preferencesProvider);
      final data = await ref.read(apiClientProvider).googleSignIn(
            idToken: outcome.idToken!,
            language: prefsState.locale.languageCode,
            gender: prefsState.gender == UserGender.unspecified ? null : prefsState.gender.apiValue,
          );
      await _applyAuthPayload(data);
      return true;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        error: GoogleAuthHelper.formatAuthError(e, isArabic: isAr),
      );
      return false;
    }
  }

  Future<void> _applyAuthPayload(Map<String, dynamic> data) async {
    final user = data['user'] as Map<String, dynamic>;
    final tokens = ref.read(tokenStorageProvider);
    await tokens.saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      email: user['email'] as String,
      displayName: user['displayName'] as String,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offlineKey, false);

    final serverGender = UserGender.fromApiString(user['gender'] as String?);
    final localGender = ref.read(preferencesProvider).gender;
    if (serverGender != UserGender.unspecified && localGender == UserGender.unspecified) {
      await ref.read(preferencesProvider.notifier).setGender(serverGender, syncRemote: false);
    } else if (serverGender == UserGender.unspecified && localGender != UserGender.unspecified) {
      unawaited(ref.read(apiClientProvider).updateProfile(gender: localGender.apiValue).catchError((_) => <String, dynamic>{}));
    }

    state = AuthSessionState(
      initialized: true,
      isAuthenticated: true,
      isOfflineGuest: false,
      email: user['email'] as String,
      displayName: user['displayName'] as String,
    );

    unawaited(ref.read(syncServiceProvider).syncNow().catchError((_) => 0));
  }

  Future<void> logout() async {
    await GoogleAuthHelper.signOutSafely();
    await ref.read(tokenStorageProvider).clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offlineKey, false);
    state = const AuthSessionState(initialized: true);
  }

  Future<bool> deleteAccount() async {
    state = state.copyWith(isBusy: true, error: null);
    try {
      if (state.isAuthenticated) {
        await ref.read(apiClientProvider).deleteAccount();
      }
      await ref.read(databaseProvider).clearAllLocalData();
      await logout();
      return true;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: '$e');
      return false;
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthSessionState>(AuthNotifier.new);

final weatherForecastProvider = FutureProvider<List<DailyForecast>>((ref) async {
  final city = ref.watch(preferencesProvider.select((p) => p.city));
  return ref.read(weatherServiceProvider).fetchSevenDayForecast(city.lat, city.lon);
});
