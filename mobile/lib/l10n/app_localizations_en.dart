// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TAQM';

  @override
  String get tagline => 'Every piece has its match.';

  @override
  String get navCloset => 'Closet';

  @override
  String get navStylist => 'Stylist';

  @override
  String get navDiary => 'Diary';

  @override
  String get navPlanner => 'Week';

  @override
  String get navProfile => 'Atelier';

  @override
  String get closetEmptyTitle => 'Your atelier rack is waiting';

  @override
  String get closetEmptySubtitle =>
      'Snap or pick any piece — we cut out the background and tag fabric & color automatically.';

  @override
  String get addPiece => 'Add Piece';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get removingBackground => 'Cutting piece from background...';

  @override
  String get analyzingWithAi => 'Analyzing fabric & palette...';

  @override
  String get garmentName => 'Garment Name';

  @override
  String get category => 'Category';

  @override
  String get catAll => 'All';

  @override
  String get catTops => 'Tops';

  @override
  String get catBottoms => 'Bottoms';

  @override
  String get catOuterwear => 'Outerwear';

  @override
  String get catShoes => 'Shoes';

  @override
  String get catAccessories => 'Accessories';

  @override
  String get catOnePiece => 'One-Piece';

  @override
  String get subType => 'Sub-type';

  @override
  String get primaryColor => 'Primary Color';

  @override
  String get pattern => 'Pattern';

  @override
  String get seasons => 'Seasons';

  @override
  String get seasonSpring => 'Spring';

  @override
  String get seasonSummer => 'Summer';

  @override
  String get seasonAutumn => 'Autumn';

  @override
  String get seasonWinter => 'Winter';

  @override
  String get seasonAll => 'All Seasons';

  @override
  String get formality => 'Formality';

  @override
  String get purchasePrice => 'Price (optional)';

  @override
  String get brand => 'Brand (optional)';

  @override
  String get notes => 'Tailor Notes';

  @override
  String get saveGarment => 'Hang Piece in Closet';

  @override
  String get garmentSaved => 'Piece hung in your closet!';

  @override
  String get deleteGarment => 'Delete Piece';

  @override
  String get editGarment => 'Edit Piece';

  @override
  String get searchCloset => 'Search your closet...';

  @override
  String get favoritesOnly => 'Favorites';

  @override
  String get stylistTitle => 'Build Me an Outfit';

  @override
  String get stylistSubtitle =>
      'Describe the occasion or mood and weather — get 3 outfits built strictly from pieces you own.';

  @override
  String get occasionLabel => 'Where are you heading?';

  @override
  String get occasionHint =>
      'e.g., evening coffee with friends, smart-casual office, outdoor wedding...';

  @override
  String get weatherLabel => 'Weather';

  @override
  String get preferencesLabel => 'Extra preferences (optional)';

  @override
  String get generateOutfits => 'Tailor 3 Outfits';

  @override
  String get generatingOutfits => 'Drafting 3 outfits from your closet...';

  @override
  String get openCanvas => 'Open Flat-Lay Canvas';

  @override
  String get saveOutfit => 'Save Outfit';

  @override
  String get outfitSaved => 'Outfit saved to your lookbook!';

  @override
  String get canvasTitle => 'Outfit Canvas';

  @override
  String get canvasHint =>
      'Drag pieces to arrange the flat-lay or tap any piece to swap from your closet';

  @override
  String get swapPiece => 'Swap Piece';

  @override
  String get logWornToday => 'Wore Today';

  @override
  String get loggedTodaySuccess =>
      'Logged to your diary & wear counts updated!';

  @override
  String get diaryTitle => 'Diary & Wardrobe Stats';

  @override
  String get tabDiary => 'Wear Diary';

  @override
  String get tabStats => 'Closet Stats';

  @override
  String get unworn30Days => 'Unworn for 30+ Days';

  @override
  String get mostWorn => 'Most Worn Pieces';

  @override
  String get costPerWear => 'Cost Per Wear';

  @override
  String get wearsByCategory => 'Wears by Category';

  @override
  String get totalPieces => 'Total Pieces';

  @override
  String get totalOutfits => 'Saved Outfits';

  @override
  String get totalLogs => 'Wear Logs';

  @override
  String get plannerTitle => 'Week Planner';

  @override
  String get plannerSubtitle =>
      'Plan the next 7 days with live weather forecasts';

  @override
  String get assignOutfit => 'Assign Outfit';

  @override
  String get clearDay => 'Clear';

  @override
  String get weatherLoadError => 'Weather unavailable right now';

  @override
  String get offlineModeBanner =>
      'Offline mode — edits saved locally and will sync when back online';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get syncing => 'Syncing...';

  @override
  String syncedCount(int count) {
    return 'Synced $count updates';
  }

  @override
  String pendingSyncBadge(int count) {
    return '$count pending sync';
  }

  @override
  String get accountSection => 'Account & Sync';

  @override
  String get signInTitle => 'Welcome to TAQM Atelier';

  @override
  String get signInSubtitle =>
      'Sign in to sync your wardrobe across devices and unlock AI styling.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get displayName => 'Display Name';

  @override
  String get login => 'Sign In';

  @override
  String get register => 'Create Account';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueOffline => 'Use Closet Offline';

  @override
  String get logout => 'Sign Out';

  @override
  String get deleteAccount => 'Delete Account Permanently';

  @override
  String get deleteAccountConfirm =>
      'Are you sure? All garments, photos, outfits, and wear logs will be permanently deleted.';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get languageLabel => 'Language';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Warm Linen';

  @override
  String get themeDark => 'Night Atelier';

  @override
  String get cityLabel => 'Weather City';

  @override
  String get aiPrivacyNotice =>
      'When using AI garment tagging or outfit generation, garment photos and closet metadata are securely processed by Google Gemini via TAQM\'s backend only. EXIF location data is automatically stripped on upload.';

  @override
  String get privacyPolicyTitle => 'Privacy & Terms';

  @override
  String get needMoreClothesError =>
      'Add at least a top & bottom (or one-piece) plus shoes to generate a complete outfit.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String wearCountLabel(int count) {
    return '$count wears';
  }

  @override
  String get egpCurrency => 'EGP';

  @override
  String get mannequinToggle => 'Mannequin Frame';
}
