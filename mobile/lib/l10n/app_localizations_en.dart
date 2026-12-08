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
      'Describe the occasion or mood and weather — get 1 tailored flat-lay outfit built strictly from pieces you own.';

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
  String get generateOutfits => 'Tailor My Outfit';

  @override
  String get generatingOutfits => 'Drafting your outfit from your closet...';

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

  @override
  String get navHome => 'Home';

  @override
  String get navFitCheck => 'Fit Check';

  @override
  String get navOutfits => 'Outfits';

  @override
  String get todaysOutfit => 'Today\'s Outfit';

  @override
  String get noOutfitPlannedToday => 'No outfit planned for today yet';

  @override
  String get quickPlanToday => 'Generate or Plan';

  @override
  String get openCloset => 'My Wardrobe';

  @override
  String get fitCheckCardTitle => 'Fit Check AI';

  @override
  String get fitCheckCardSubtitle =>
      'Analyze your look & swap with pieces from your closet';

  @override
  String get batchUploadTitle => 'Add Pieces';

  @override
  String get singleUploadTab => 'Single Piece';

  @override
  String get batchUploadTab => 'Multiple Pieces';

  @override
  String get pickMultipleGallery => 'Select Multiple Photos';

  @override
  String get captureMoreCamera => 'Add Camera Photo';

  @override
  String get addMorePhotos => 'Add More';

  @override
  String startBatchProcessing(int count) {
    return 'Process $count Pieces';
  }

  @override
  String get retryFailedOnly => 'Retry Failed Only';

  @override
  String get statusWaiting => 'Waiting';

  @override
  String get statusRemovingBg => 'Removing Background';

  @override
  String get statusAnalyzing => 'Analyzing';

  @override
  String get statusSaving => 'Saving';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusFailed => 'Failed';

  @override
  String batchSummaryStats(int completed, int failed) {
    return '$completed completed • $failed failed';
  }

  @override
  String get duplicateSkipped => 'Skipped duplicate photo';

  @override
  String get originalPhotoBadge => 'Original';

  @override
  String get processedPhotoBadge => 'Processed PNG';

  @override
  String get recalculateLayout => 'Arrange Flat-Lay';

  @override
  String get shareOutfit => 'Share Flat-Lay';

  @override
  String get viewItemDetails => 'Piece Details';

  @override
  String get flatLayHint =>
      'Tap any piece to inspect, swap from your wardrobe, or drag to arrange';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortMostWorn => 'Most Worn';

  @override
  String get sortColor => 'Color';

  @override
  String get fitCheckIntroTitle => 'Personal AI Fit Check';

  @override
  String get fitCheckIntroSubtitle =>
      'Get calm, styling-focused feedback on color balance & occasion fit, plus real upgrades from your wardrobe.';

  @override
  String get fitCheckPrivacyBanner =>
      'Privacy first: Fit Check photos are analyzed securely in memory and never permanently stored.';

  @override
  String get occasionOptional => 'Occasion (Optional)';

  @override
  String get occCasual => 'Casual';

  @override
  String get occSmartCasual => 'Smart Casual';

  @override
  String get occFormal => 'Formal';

  @override
  String get occWork => 'Work';

  @override
  String get occDate => 'Date';

  @override
  String get occParty => 'Party';

  @override
  String get occOther => 'Other';

  @override
  String get analyzeMyFit => 'Analyze My Outfit';

  @override
  String get analyzingFitStep1 => 'Preparing outfit photo securely...';

  @override
  String get analyzingFitStep2 => 'Evaluating color harmony & proportions...';

  @override
  String get analyzingFitStep3 => 'Checking occasion suitability...';

  @override
  String get strongestElements => 'What Works Well';

  @override
  String get improvementsTitle => 'Could Be Improved';

  @override
  String get stylingTipsTitle => 'Styling Notes';

  @override
  String get improveMyOutfit => 'Improve My Outfit';

  @override
  String get improvingFromCloset =>
      'Matching replacements from your wardrobe...';

  @override
  String get beforeAfterTitle => 'Before & After';

  @override
  String get originalLook => 'Your Photo';

  @override
  String get improvedFlatLay => 'Improved Flat-Lay';

  @override
  String get acceptReplacement => 'Accept';

  @override
  String get rejectReplacement => 'Skip';

  @override
  String get saveImprovedOutfit => 'Save Improved Outfit';

  @override
  String get noSuitableReplacements =>
      'No stronger replacement found in your current closet';

  @override
  String get retakePhoto => 'Change Photo';

  @override
  String coordinationScoreLabel(int score) {
    return 'Coordination $score/10';
  }

  @override
  String get clothingStudioTitle => 'Clothing Photo Studio';

  @override
  String get clothingStudioSubtitle =>
      'On-device cutout, lighting balance, crisp fabric details & transparent PNG export.';

  @override
  String get studioFreeOnDeviceBadge => '100% Free On-Device';

  @override
  String get studioItemTypeLabel => 'Item Type';

  @override
  String get studioTypeTshirt => 'T-shirt';

  @override
  String get studioTypeShirt => 'Shirt';

  @override
  String get studioTypeHoodie => 'Hoodie';

  @override
  String get studioTypeJacket => 'Jacket';

  @override
  String get studioTypePants => 'Pants';

  @override
  String get studioTypeJeans => 'Jeans';

  @override
  String get studioTypeShoes => 'Shoes';

  @override
  String get studioTypeBag => 'Bag';

  @override
  String get studioTypeAccessory => 'Accessory';

  @override
  String get studioStageLoading => 'Preparing original photo safely...';

  @override
  String get studioStageIsolating => 'Isolating clothing item on-device...';

  @override
  String get studioStageEnhancing =>
      'Balancing lighting, color & fabric texture...';

  @override
  String get studioStageSaving => 'Centering & exporting lossless PNG...';

  @override
  String get studioCancel => 'Cancel';

  @override
  String get studioRetry => 'Retry';

  @override
  String get studioBeforeLabel => 'Original';

  @override
  String get studioAfterLabel => 'Studio PNG';

  @override
  String get studioWhiteBg => 'Pure White';

  @override
  String get studioTransparentBg => 'Transparent';

  @override
  String get studioSavePng => 'Save Studio PNG';

  @override
  String get studioSavedSuccess => 'Saved high-quality PNG to Studio Gallery!';

  @override
  String get studioAddToCloset => 'Save to Wardrobe';

  @override
  String get studioAddedToCloset => 'Added studio piece to your wardrobe!';

  @override
  String get studioExportShare => 'Export / Share PNG';

  @override
  String get studioAiProEnhance => 'AI Studio Enhance (Optional)';

  @override
  String get studioAiProQuotaNote =>
      'Cloud Gemini image editing requires billing on your API key. Free on-device studio cutout is kept ready to save.';

  @override
  String get studioGalleryTitle => 'Saved Studio Gallery';

  @override
  String get studioGalleryEmpty =>
      'No saved studio cutouts yet. Capture or pick any clothing piece above.';

  @override
  String get studioDeleteConfirm =>
      'Remove this photo from Studio Gallery? Your original photo will not be touched.';

  @override
  String get studioLimitationNote =>
      'Tip: Photograph a single piece laid flat or held cleanly for crispest free on-device isolation.';

  @override
  String get tryAnotherOutfit => 'Try Another Outfit';

  @override
  String get needMoreClothesMale =>
      'Add at least a shirt/t-shirt, pants, and shoes to tailor a complete outfit.';

  @override
  String get genderLabel => 'Style Profile';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderPromptTitle => 'Choose Your Style Profile';

  @override
  String get genderPromptSubtitle =>
      'Select Male or Female so TAQM tailors outfits, Fit Check & studio items to your wardrobe.';

  @override
  String get studioFilterLabel => 'Cutout Filter';

  @override
  String get studioFilterNatural => 'Natural';

  @override
  String get studioFilterStudioCrisp => 'Studio Crisp';

  @override
  String get studioFilterWarm => 'Warm';

  @override
  String get studioFilterCool => 'Cool';

  @override
  String get studioFilterVibrant => 'Color Pop';

  @override
  String get studioFilterMatte => 'Soft Matte';

  @override
  String get studioBackdropLabel => 'Composer Backdrop';

  @override
  String get studioBackdropCream => 'Cream';

  @override
  String get studioBackdropStone => 'Stone';

  @override
  String get studioShadowLabel => 'Soft Shadow';

  @override
  String get studioTypeDress => 'Dress';

  @override
  String get studioTypeSkirt => 'Skirt';

  @override
  String get outfitFilterLabel => 'Outfit Studio Filter';

  @override
  String outfitSavedToggle(int count) {
    return 'Saved Looks ($count)';
  }

  @override
  String get outfitLikeSave => 'Save Look';

  @override
  String get outfitSharePng => 'Share Look';
}
