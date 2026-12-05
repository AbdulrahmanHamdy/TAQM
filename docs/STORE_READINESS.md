# Store Readiness & Release Signing Checklist

## 1. Generating the Android Release Keystore
Run once locally (never commit `taqm-release.jks` or `key.properties`):

```bash
keytool -genkey -v -keystore taqm-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias taqm
```

Encode to Base64 for GitHub Actions secrets:
```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("taqm-release.jks")) | Set-Clipboard
```

Add the following **GitHub Repository Secrets**:
- `ANDROID_KEYSTORE_BASE64`: base64 contents of `taqm-release.jks`
- `ANDROID_KEY_ALIAS`: `taqm`
- `ANDROID_KEY_PASSWORD`: key password
- `ANDROID_STORE_PASSWORD`: keystore password
- `TAQM_API_BASE_URL`: `https://taqm.runasp.net/api/v1`
- `TAQM_GOOGLE_SERVER_CLIENT_ID`: Google Web OAuth Client ID (for Google Sign-In)

## 2. Triggering Signed Release APK & AAB
```bash
git tag v1.0.0
git push origin v1.0.0
```
The `.github/workflows/release-android.yml` workflow will automatically run tests, build signed `app-release.apk` and `app-release.aab`, and attach both to the GitHub Release.

## 3. Google Play & Apple App Store Compliance
- [x] In-app account deletion (`DELETE /api/v1/auth/account`) removing database rows and uploaded images
- [x] Explicit in-app disclosure that images/closet metadata are sent to Google Gemini via TAQM backend
- [x] Automatic server-side EXIF/GPS metadata stripping via `SkiaSharp`
- [x] Arabic (RTL) and English (LTR) localization complete
- [x] Adaptive Android launcher icon, iOS icon, and native splash screen generated from official TAQM crest
- [ ] Host final Privacy Policy & Terms URLs on `taqm.app` / `taqm.runasp.net` before store submission
- [ ] Configure Google OAuth Client IDs (Android SHA-1 + Web Client ID) for Google Sign-In in production
