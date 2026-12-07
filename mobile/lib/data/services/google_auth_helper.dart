import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:taqm_mobile/core/constants/app_config.dart';
import 'package:taqm_mobile/data/remote/api_client.dart';

class GoogleSignInOutcome {
  final String? idToken;
  final String? email;
  final String? displayName;
  final String? firebaseUid;
  final bool canceled;
  final String? errorMessage;

  const GoogleSignInOutcome({
    this.idToken,
    this.email,
    this.displayName,
    this.firebaseUid,
    this.canceled = false,
    this.errorMessage,
  });

  bool get isSuccess => idToken != null && idToken!.isNotEmpty && errorMessage == null && !canceled;
}

class GoogleAuthHelper {
  static bool _googleInitialized = false;

  static bool get isFirebaseReady {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<GoogleSignInOutcome> authenticate({bool isArabic = false}) async {
    try {
      final serverClientId = AppConfig.googleServerClientId.trim();

      if (!isFirebaseReady && serverClientId.isEmpty) {
        return GoogleSignInOutcome(
          errorMessage: isArabic
              ? 'تسجيل الدخول بحساب جوجل غير مهيأ بعد: أضف google-services.json في mobile/android/app واضبط TAQM_GOOGLE_SERVER_CLIENT_ID بمعرّف Web Client ID.'
              : 'Google Sign-In is not configured yet: add google-services.json in mobile/android/app and configure TAQM_GOOGLE_SERVER_CLIENT_ID.',
        );
      }

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
        );
        _googleInitialized = true;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final auth = account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        return GoogleSignInOutcome(
          errorMessage: isArabic
              ? 'لم يتم استلام رمز التحقق (ID Token) من جوجل. تأكد من إعداد Web Client ID و SHA-1 في Firebase / Google Cloud.'
              : 'Google did not return an ID token. Verify your OAuth Web Client ID and SHA-1 fingerprint in Firebase / Google Cloud Console.',
        );
      }

      String? firebaseUid;
      String? resolvedEmail = account.email.isNotEmpty ? account.email : null;
      String? resolvedName = account.displayName;

      if (isFirebaseReady) {
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
        final fbUser = userCred.user;
        firebaseUid = fbUser?.uid;
        resolvedEmail ??= fbUser?.email;
        resolvedName ??= fbUser?.displayName;
      }

      return GoogleSignInOutcome(
        idToken: idToken,
        email: resolvedEmail,
        displayName: resolvedName,
        firebaseUid: firebaseUid,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return GoogleSignInOutcome(
          canceled: true,
          errorMessage: isArabic ? 'تم إلغاء تسجيل الدخول بجوجل.' : 'Google Sign-In was canceled.',
        );
      }
      return GoogleSignInOutcome(
        errorMessage: mapGoogleException(e, isArabic: isArabic),
      );
    } on FirebaseAuthException catch (e) {
      return GoogleSignInOutcome(
        errorMessage: mapFirebaseAuthException(e, isArabic: isArabic),
      );
    } on SocketException {
      return GoogleSignInOutcome(
        errorMessage: isArabic
            ? 'تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.'
            : 'Network error while signing in with Google. Check your internet connection and retry.',
      );
    } catch (e) {
      return GoogleSignInOutcome(
        errorMessage: formatAuthError(e, isArabic: isArabic),
      );
    }
  }

  static Future<void> signOutSafely() async {
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    try {
      if (isFirebaseReady && FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {}
  }

  static String mapGoogleException(GoogleSignInException e, {bool isArabic = false}) {
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return isArabic ? 'تم إلغاء تسجيل الدخول بجوجل.' : 'Google Sign-In was canceled.';
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return isArabic
            ? 'إعدادات Google OAuth / Firebase غير مكتملة (تأكد من google-services.json وبصمات SHA-1 / SHA-256 و Web Client ID).'
            : 'Missing or invalid Google OAuth / Firebase configuration. Verify google-services.json, SHA-1/SHA-256 fingerprints, and Web Client ID.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return isArabic
            ? 'تعذر فتح نافذة اختيار حساب جوجل أو خدمات Google Play غير متاحة على الجهاز.'
            : 'Google Play Services account picker is unavailable on this device.';
      default:
        final desc = e.description ?? e.code.name;
        return isArabic ? 'فشل تسجيل الدخول بجوجل: $desc' : 'Google Sign-In failed: $desc';
    }
  }

  static String mapFirebaseAuthException(FirebaseAuthException e, {bool isArabic = false}) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return isArabic
            ? 'هذا البريد مسجل بالفعل بطريقة دخول مختلفة. جرب الدخول بالبريد وكلمة المرور.'
            : 'An account already exists with the same email using a different sign-in method.';
      case 'invalid-credential':
      case 'invalid-id-token':
        return isArabic
            ? 'بيانات اعتماد جوجل غير صالحة أو منتهية الصلاحية. حاول مرة أخرى.'
            : 'The Google credential is invalid or expired. Please try again.';
      case 'network-request-failed':
        return isArabic
            ? 'تعذر الاتصال بخدمة المصادقة. تحقق من الإنترنت وحاول مرة أخرى.'
            : 'Network error communicating with Firebase Authentication.';
      case 'user-disabled':
        return isArabic ? 'تم تعطيل هذا الحساب.' : 'This account has been disabled.';
      default:
        return isArabic
            ? 'تعذر إكمال المصادقة عبر Firebase (${e.code}).'
            : 'Firebase authentication failed (${e.code}).';
    }
  }

  static String formatAuthError(Object e, {bool isArabic = false}) {
    if (e is GoogleSignInException) return mapGoogleException(e, isArabic: isArabic);
    if (e is FirebaseAuthException) return mapFirebaseAuthException(e, isArabic: isArabic);
    if (e is ApiException) {
      if (e.statusCode == 503) {
        return isArabic
            ? 'تسجيل الدخول بجوجل غير مهيأ على الخادم (أضف GoogleAuth:ClientId في إعدادات الخادم).'
            : 'Google Sign-In is not configured on the backend server yet (GoogleAuth:ClientId is missing).';
      }
      return e.message;
    }
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        return isArabic
            ? 'انتهت مهلة الاتصال بالخادم. تحقق من الإنترنت وحاول مرة أخرى.'
            : 'Connection timed out while contacting the server. Check your internet connection.';
      }
      return e.message ?? (isArabic ? 'خطأ في الاتصال بالخادم.' : 'Server communication error.');
    }
    if (e is SocketException) {
      return isArabic
          ? 'لا يوجد اتصال بالإنترنت.'
          : 'No internet connection detected.';
    }
    return '$e';
  }
}
