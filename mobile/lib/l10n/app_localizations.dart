import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'طقم'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In ar, this message translates to:
  /// **'كل قطعة ليها طقمها'**
  String get tagline;

  /// No description provided for @navCloset.
  ///
  /// In ar, this message translates to:
  /// **'الدولاب'**
  String get navCloset;

  /// No description provided for @navStylist.
  ///
  /// In ar, this message translates to:
  /// **'ابنيلي طقم'**
  String get navStylist;

  /// No description provided for @navDiary.
  ///
  /// In ar, this message translates to:
  /// **'اليوميات'**
  String get navDiary;

  /// No description provided for @navPlanner.
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع'**
  String get navPlanner;

  /// No description provided for @navProfile.
  ///
  /// In ar, this message translates to:
  /// **'المشغل'**
  String get navProfile;

  /// No description provided for @closetEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدولاب مستني أول قطعة'**
  String get closetEmptyTitle;

  /// No description provided for @closetEmptySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'صوّر أي قطعة من هدومك وهنقص الخلفية ونرتبلك بياناتها تلقائي.'**
  String get closetEmptySubtitle;

  /// No description provided for @addPiece.
  ///
  /// In ar, this message translates to:
  /// **'أضف قطعة'**
  String get addPiece;

  /// No description provided for @takePhoto.
  ///
  /// In ar, this message translates to:
  /// **'التقط صورة'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In ar, this message translates to:
  /// **'اختار من المعرض'**
  String get chooseFromGallery;

  /// No description provided for @removingBackground.
  ///
  /// In ar, this message translates to:
  /// **'بنفصل القطعة عن الخلفية...'**
  String get removingBackground;

  /// No description provided for @analyzingWithAi.
  ///
  /// In ar, this message translates to:
  /// **'بنحلل القماش واللون...'**
  String get analyzingWithAi;

  /// No description provided for @garmentName.
  ///
  /// In ar, this message translates to:
  /// **'اسم القطعة'**
  String get garmentName;

  /// No description provided for @category.
  ///
  /// In ar, this message translates to:
  /// **'الفئة'**
  String get category;

  /// No description provided for @catAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get catAll;

  /// No description provided for @catTops.
  ///
  /// In ar, this message translates to:
  /// **'بلوزات وتيشيرتات'**
  String get catTops;

  /// No description provided for @catBottoms.
  ///
  /// In ar, this message translates to:
  /// **'بناطيل وجيبات'**
  String get catBottoms;

  /// No description provided for @catOuterwear.
  ///
  /// In ar, this message translates to:
  /// **'جاكيتات وبليزر'**
  String get catOuterwear;

  /// No description provided for @catShoes.
  ///
  /// In ar, this message translates to:
  /// **'أحذية'**
  String get catShoes;

  /// No description provided for @catAccessories.
  ///
  /// In ar, this message translates to:
  /// **'إكسسوارات'**
  String get catAccessories;

  /// No description provided for @catOnePiece.
  ///
  /// In ar, this message translates to:
  /// **'فستان / قطعة واحدة'**
  String get catOnePiece;

  /// No description provided for @subType.
  ///
  /// In ar, this message translates to:
  /// **'النوع الفرعي'**
  String get subType;

  /// No description provided for @primaryColor.
  ///
  /// In ar, this message translates to:
  /// **'اللون الأساسي'**
  String get primaryColor;

  /// No description provided for @pattern.
  ///
  /// In ar, this message translates to:
  /// **'النقشة'**
  String get pattern;

  /// No description provided for @seasons.
  ///
  /// In ar, this message translates to:
  /// **'المواسم'**
  String get seasons;

  /// No description provided for @seasonSpring.
  ///
  /// In ar, this message translates to:
  /// **'ربيع'**
  String get seasonSpring;

  /// No description provided for @seasonSummer.
  ///
  /// In ar, this message translates to:
  /// **'صيف'**
  String get seasonSummer;

  /// No description provided for @seasonAutumn.
  ///
  /// In ar, this message translates to:
  /// **'خريف'**
  String get seasonAutumn;

  /// No description provided for @seasonWinter.
  ///
  /// In ar, this message translates to:
  /// **'شتاء'**
  String get seasonWinter;

  /// No description provided for @seasonAll.
  ///
  /// In ar, this message translates to:
  /// **'كل الفصول'**
  String get seasonAll;

  /// No description provided for @formality.
  ///
  /// In ar, this message translates to:
  /// **'درجة الرسمية'**
  String get formality;

  /// No description provided for @purchasePrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر (اختياري)'**
  String get purchasePrice;

  /// No description provided for @brand.
  ///
  /// In ar, this message translates to:
  /// **'البراند (اختياري)'**
  String get brand;

  /// No description provided for @notes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الخياط'**
  String get notes;

  /// No description provided for @saveGarment.
  ///
  /// In ar, this message translates to:
  /// **'علّق القطعة في الدولاب'**
  String get saveGarment;

  /// No description provided for @garmentSaved.
  ///
  /// In ar, this message translates to:
  /// **'اتعلقت القطعة في دولابك!'**
  String get garmentSaved;

  /// No description provided for @deleteGarment.
  ///
  /// In ar, this message translates to:
  /// **'حذف القطعة'**
  String get deleteGarment;

  /// No description provided for @editGarment.
  ///
  /// In ar, this message translates to:
  /// **'تعديل القطعة'**
  String get editGarment;

  /// No description provided for @searchCloset.
  ///
  /// In ar, this message translates to:
  /// **'دور في دولابك...'**
  String get searchCloset;

  /// No description provided for @favoritesOnly.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get favoritesOnly;

  /// No description provided for @stylistTitle.
  ///
  /// In ar, this message translates to:
  /// **'ابنيلي طقم'**
  String get stylistTitle;

  /// No description provided for @stylistSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'احكيلي المناسبة أو المود والطقس، وهنطلّعلك طقم متناسق في المرة من دولابك الفعلي.'**
  String get stylistSubtitle;

  /// No description provided for @occasionLabel.
  ///
  /// In ar, this message translates to:
  /// **'رايح فين النهاردة؟'**
  String get occasionLabel;

  /// No description provided for @occasionHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلاً: خروجة قهوة بالليل، اجتماع شغل كاجوال، فرح نهاري...'**
  String get occasionHint;

  /// No description provided for @weatherLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة الجو'**
  String get weatherLabel;

  /// No description provided for @preferencesLabel.
  ///
  /// In ar, this message translates to:
  /// **'تفضيلات إضافية (اختياري)'**
  String get preferencesLabel;

  /// No description provided for @generateOutfits.
  ///
  /// In ar, this message translates to:
  /// **'صمّملي طقم'**
  String get generateOutfits;

  /// No description provided for @generatingOutfits.
  ///
  /// In ar, this message translates to:
  /// **'بنفصّل طقم متناسق من دولابك...'**
  String get generatingOutfits;

  /// No description provided for @openCanvas.
  ///
  /// In ar, this message translates to:
  /// **'افتح على الطاولة'**
  String get openCanvas;

  /// No description provided for @saveOutfit.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الطقم'**
  String get saveOutfit;

  /// No description provided for @outfitSaved.
  ///
  /// In ar, this message translates to:
  /// **'الطقم اتحفظ في دولابك!'**
  String get outfitSaved;

  /// No description provided for @canvasTitle.
  ///
  /// In ar, this message translates to:
  /// **'طاولة التنسيق'**
  String get canvasTitle;

  /// No description provided for @canvasHint.
  ///
  /// In ar, this message translates to:
  /// **'اسحب القطع عشان ترتبها أو اضغط على أي قطعة لتبديلها من دولابك'**
  String get canvasHint;

  /// No description provided for @swapPiece.
  ///
  /// In ar, this message translates to:
  /// **'بدّل القطعة'**
  String get swapPiece;

  /// No description provided for @logWornToday.
  ///
  /// In ar, this message translates to:
  /// **'لبسته النهاردة'**
  String get logWornToday;

  /// No description provided for @loggedTodaySuccess.
  ///
  /// In ar, this message translates to:
  /// **'اتسجل في يومياتك واتحدث عداد اللبس!'**
  String get loggedTodaySuccess;

  /// No description provided for @diaryTitle.
  ///
  /// In ar, this message translates to:
  /// **'اليوميات والإحصائيات'**
  String get diaryTitle;

  /// No description provided for @tabDiary.
  ///
  /// In ar, this message translates to:
  /// **'السجل اليومي'**
  String get tabDiary;

  /// No description provided for @tabStats.
  ///
  /// In ar, this message translates to:
  /// **'إحصائيات الدولاب'**
  String get tabStats;

  /// No description provided for @unworn30Days.
  ///
  /// In ar, this message translates to:
  /// **'قطع بقالها +٣٠ يوم متلبستش'**
  String get unworn30Days;

  /// No description provided for @mostWorn.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر لبساً'**
  String get mostWorn;

  /// No description provided for @costPerWear.
  ///
  /// In ar, this message translates to:
  /// **'تكلفة المرة الواحدة'**
  String get costPerWear;

  /// No description provided for @wearsByCategory.
  ///
  /// In ar, this message translates to:
  /// **'اللبس حسب الفئة'**
  String get wearsByCategory;

  /// No description provided for @totalPieces.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي القطع'**
  String get totalPieces;

  /// No description provided for @totalOutfits.
  ///
  /// In ar, this message translates to:
  /// **'الأطقم المحفوظة'**
  String get totalOutfits;

  /// No description provided for @totalLogs.
  ///
  /// In ar, this message translates to:
  /// **'مرات اللبس'**
  String get totalLogs;

  /// No description provided for @plannerTitle.
  ///
  /// In ar, this message translates to:
  /// **'خطة الأسبوع'**
  String get plannerTitle;

  /// No description provided for @plannerSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'رتّب أطقم الـ ٧ أيام الجاية مع توقعات الطقس'**
  String get plannerSubtitle;

  /// No description provided for @assignOutfit.
  ///
  /// In ar, this message translates to:
  /// **'اختار طقم لليوم'**
  String get assignOutfit;

  /// No description provided for @clearDay.
  ///
  /// In ar, this message translates to:
  /// **'إزالة'**
  String get clearDay;

  /// No description provided for @weatherLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الطقس حالياً'**
  String get weatherLoadError;

  /// No description provided for @offlineModeBanner.
  ///
  /// In ar, this message translates to:
  /// **'وضع أوفلاين — تعديلاتك محفوظة وهتتزامن أول ما النت يرجع'**
  String get offlineModeBanner;

  /// No description provided for @syncNow.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة الآن'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In ar, this message translates to:
  /// **'جاري المزامنة...'**
  String get syncing;

  /// No description provided for @syncedCount.
  ///
  /// In ar, this message translates to:
  /// **'تمت مزامنة {count} تعديل'**
  String syncedCount(int count);

  /// No description provided for @pendingSyncBadge.
  ///
  /// In ar, this message translates to:
  /// **'{count} بانتظار المزامنة'**
  String pendingSyncBadge(int count);

  /// No description provided for @accountSection.
  ///
  /// In ar, this message translates to:
  /// **'الحساب والمزامنة'**
  String get accountSection;

  /// No description provided for @signInTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بك في مشغل طقم'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك عشان تزامن دولابك وتستخدم المصمم الذكي.'**
  String get signInSubtitle;

  /// No description provided for @email.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get email;

  /// No description provided for @password.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get password;

  /// No description provided for @displayName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get displayName;

  /// No description provided for @login.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get login;

  /// No description provided for @register.
  ///
  /// In ar, this message translates to:
  /// **'حساب جديد'**
  String get register;

  /// No description provided for @continueWithGoogle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بحساب Google'**
  String get continueWithGoogle;

  /// No description provided for @continueOffline.
  ///
  /// In ar, this message translates to:
  /// **'تصفح الدولاب أوفلاين'**
  String get continueOffline;

  /// No description provided for @logout.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد؟ سيتم حذف كل قطعك وصورك وأطقمك نهائياً من السيرفر والجهاز.'**
  String get deleteAccountConfirm;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @languageLabel.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get languageLabel;

  /// No description provided for @themeLabel.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'تلقائي'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'كتان فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'ليل المشغل'**
  String get themeDark;

  /// No description provided for @cityLabel.
  ///
  /// In ar, this message translates to:
  /// **'المدينة للطقس'**
  String get cityLabel;

  /// No description provided for @aiPrivacyNotice.
  ///
  /// In ar, this message translates to:
  /// **'عند استخدام التحليل أو اقتراح الأطقم بالذكاء الاصطناعي، يتم إرسال صورة القطعة أو بيانات دولابك بأمان لخدمة Google Gemini عبر خادم طقم فقط، مع مسح بيانات الموقع (EXIF) من الصور تلقائياً.'**
  String get aiPrivacyNotice;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية والشروط'**
  String get privacyPolicyTitle;

  /// No description provided for @needMoreClothesError.
  ///
  /// In ar, this message translates to:
  /// **'أضف على الأقل تيشيرت وبنطلون (أو فستان) وحذاء عشان نقدر نبني لك طقم متكامل.'**
  String get needMoreClothesError;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حصل خطأ بسيط، جرّب تاني.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @wearCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'{count} مرة لبس'**
  String wearCountLabel(int count);

  /// No description provided for @egpCurrency.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get egpCurrency;

  /// No description provided for @mannequinToggle.
  ///
  /// In ar, this message translates to:
  /// **'إطار المانيكان'**
  String get mannequinToggle;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navFitCheck.
  ///
  /// In ar, this message translates to:
  /// **'فحص اللبس'**
  String get navFitCheck;

  /// No description provided for @navOutfits.
  ///
  /// In ar, this message translates to:
  /// **'الأطقم'**
  String get navOutfits;

  /// No description provided for @todaysOutfit.
  ///
  /// In ar, this message translates to:
  /// **'طقم النهاردة'**
  String get todaysOutfit;

  /// No description provided for @noOutfitPlannedToday.
  ///
  /// In ar, this message translates to:
  /// **'مفيش طقم متخطط للنهاردة لسه'**
  String get noOutfitPlannedToday;

  /// No description provided for @quickPlanToday.
  ///
  /// In ar, this message translates to:
  /// **'صمّم أو خطط طقم'**
  String get quickPlanToday;

  /// No description provided for @openCloset.
  ///
  /// In ar, this message translates to:
  /// **'دولابي'**
  String get openCloset;

  /// No description provided for @fitCheckCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'فحص الإطلالة الذكي'**
  String get fitCheckCardTitle;

  /// No description provided for @fitCheckCardSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'قيّم تنسيق لبسك واقتراحات تطوير من دولابك الفعلي'**
  String get fitCheckCardSubtitle;

  /// No description provided for @batchUploadTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة قطع'**
  String get batchUploadTitle;

  /// No description provided for @singleUploadTab.
  ///
  /// In ar, this message translates to:
  /// **'قطعة واحدة'**
  String get singleUploadTab;

  /// No description provided for @batchUploadTab.
  ///
  /// In ar, this message translates to:
  /// **'رفع عدة صور'**
  String get batchUploadTab;

  /// No description provided for @pickMultipleGallery.
  ///
  /// In ar, this message translates to:
  /// **'اختر عدة صور من المعرض'**
  String get pickMultipleGallery;

  /// No description provided for @captureMoreCamera.
  ///
  /// In ar, this message translates to:
  /// **'التقط بالكاميرا'**
  String get captureMoreCamera;

  /// No description provided for @addMorePhotos.
  ///
  /// In ar, this message translates to:
  /// **'إضافة المزيد'**
  String get addMorePhotos;

  /// No description provided for @startBatchProcessing.
  ///
  /// In ar, this message translates to:
  /// **'معالجة {count} قطع'**
  String startBatchProcessing(int count);

  /// No description provided for @retryFailedOnly.
  ///
  /// In ar, this message translates to:
  /// **'إعادة محاولة الفاشل'**
  String get retryFailedOnly;

  /// No description provided for @statusWaiting.
  ///
  /// In ar, this message translates to:
  /// **'في الانتظار'**
  String get statusWaiting;

  /// No description provided for @statusRemovingBg.
  ///
  /// In ar, this message translates to:
  /// **'فصل الخلفية'**
  String get statusRemovingBg;

  /// No description provided for @statusAnalyzing.
  ///
  /// In ar, this message translates to:
  /// **'جاري التحليل'**
  String get statusAnalyzing;

  /// No description provided for @statusSaving.
  ///
  /// In ar, this message translates to:
  /// **'جاري الحفظ'**
  String get statusSaving;

  /// No description provided for @statusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
  String get statusCompleted;

  /// No description provided for @statusFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل'**
  String get statusFailed;

  /// No description provided for @batchSummaryStats.
  ///
  /// In ar, this message translates to:
  /// **'{completed} مكتملة • {failed} فشلت'**
  String batchSummaryStats(int completed, int failed);

  /// No description provided for @duplicateSkipped.
  ///
  /// In ar, this message translates to:
  /// **'تم تخطي صورة مكررة'**
  String get duplicateSkipped;

  /// No description provided for @originalPhotoBadge.
  ///
  /// In ar, this message translates to:
  /// **'الأصلية'**
  String get originalPhotoBadge;

  /// No description provided for @processedPhotoBadge.
  ///
  /// In ar, this message translates to:
  /// **'مفرغة PNG'**
  String get processedPhotoBadge;

  /// No description provided for @recalculateLayout.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ترتيب الطاولة'**
  String get recalculateLayout;

  /// No description provided for @shareOutfit.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الصورة'**
  String get shareOutfit;

  /// No description provided for @viewItemDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل القطعة'**
  String get viewItemDetails;

  /// No description provided for @flatLayHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على أي قطعة لعرض تفاصيلها أو تبديلها من دولابك أو اسحب لترتيبها'**
  String get flatLayHint;

  /// No description provided for @sortNewest.
  ///
  /// In ar, this message translates to:
  /// **'الأحدث'**
  String get sortNewest;

  /// No description provided for @sortMostWorn.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر لبساً'**
  String get sortMostWorn;

  /// No description provided for @sortColor.
  ///
  /// In ar, this message translates to:
  /// **'اللون'**
  String get sortColor;

  /// No description provided for @fitCheckIntroTitle.
  ///
  /// In ar, this message translates to:
  /// **'فحص الإطلالة بالذكاء الاصطناعي'**
  String get fitCheckIntroTitle;

  /// No description provided for @fitCheckIntroSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تحليل هادئ لتناسق الألوان وملاءمة المناسبة، مع بدائل حقيقية من دولابك لو حابب تطور الطقم.'**
  String get fitCheckIntroSubtitle;

  /// No description provided for @fitCheckPrivacyBanner.
  ///
  /// In ar, this message translates to:
  /// **'خصوصيتك أولاً: صور فحص اللبس تُحلل بأمان في الذاكرة ولا يتم حفظها نهائياً.'**
  String get fitCheckPrivacyBanner;

  /// No description provided for @occasionOptional.
  ///
  /// In ar, this message translates to:
  /// **'المناسبة (اختياري)'**
  String get occasionOptional;

  /// No description provided for @occCasual.
  ///
  /// In ar, this message translates to:
  /// **'كاجوال'**
  String get occCasual;

  /// No description provided for @occSmartCasual.
  ///
  /// In ar, this message translates to:
  /// **'سمارت كاجوال'**
  String get occSmartCasual;

  /// No description provided for @occFormal.
  ///
  /// In ar, this message translates to:
  /// **'رسمي'**
  String get occFormal;

  /// No description provided for @occWork.
  ///
  /// In ar, this message translates to:
  /// **'شغل'**
  String get occWork;

  /// No description provided for @occDate.
  ///
  /// In ar, this message translates to:
  /// **'خروجة خاصة'**
  String get occDate;

  /// No description provided for @occParty.
  ///
  /// In ar, this message translates to:
  /// **'حفلة'**
  String get occParty;

  /// No description provided for @occOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get occOther;

  /// No description provided for @analyzeMyFit.
  ///
  /// In ar, this message translates to:
  /// **'قيّم الإطلالة'**
  String get analyzeMyFit;

  /// No description provided for @analyzingFitStep1.
  ///
  /// In ar, this message translates to:
  /// **'بنجهز الصورة بأمان...'**
  String get analyzingFitStep1;

  /// No description provided for @analyzingFitStep2.
  ///
  /// In ar, this message translates to:
  /// **'بنحلل تناسق الألوان والستايل...'**
  String get analyzingFitStep2;

  /// No description provided for @analyzingFitStep3.
  ///
  /// In ar, this message translates to:
  /// **'بنراجع ملاءمتها للمناسبة...'**
  String get analyzingFitStep3;

  /// No description provided for @strongestElements.
  ///
  /// In ar, this message translates to:
  /// **'نقاط القوة'**
  String get strongestElements;

  /// No description provided for @improvementsTitle.
  ///
  /// In ar, this message translates to:
  /// **'اقتراحات تحسين'**
  String get improvementsTitle;

  /// No description provided for @stylingTipsTitle.
  ///
  /// In ar, this message translates to:
  /// **'نصائح إضافية'**
  String get stylingTipsTitle;

  /// No description provided for @improveMyOutfit.
  ///
  /// In ar, this message translates to:
  /// **'طوّر الطقم من دولابي'**
  String get improveMyOutfit;

  /// No description provided for @improvingFromCloset.
  ///
  /// In ar, this message translates to:
  /// **'بندوّر في دولابك على بدائل أنسب...'**
  String get improvingFromCloset;

  /// No description provided for @beforeAfterTitle.
  ///
  /// In ar, this message translates to:
  /// **'قبل وبعد'**
  String get beforeAfterTitle;

  /// No description provided for @originalLook.
  ///
  /// In ar, this message translates to:
  /// **'صورتك الحالية'**
  String get originalLook;

  /// No description provided for @improvedFlatLay.
  ///
  /// In ar, this message translates to:
  /// **'التنسيق المطوّر'**
  String get improvedFlatLay;

  /// No description provided for @acceptReplacement.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد'**
  String get acceptReplacement;

  /// No description provided for @rejectReplacement.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get rejectReplacement;

  /// No description provided for @saveImprovedOutfit.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الطقم المطوّر'**
  String get saveImprovedOutfit;

  /// No description provided for @noSuitableReplacements.
  ///
  /// In ar, this message translates to:
  /// **'مفيش بديل أنسب حالياً في دولابك'**
  String get noSuitableReplacements;

  /// No description provided for @retakePhoto.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الصورة'**
  String get retakePhoto;

  /// No description provided for @coordinationScoreLabel.
  ///
  /// In ar, this message translates to:
  /// **'التناسق {score}/10'**
  String coordinationScoreLabel(int score);

  /// No description provided for @clothingStudioTitle.
  ///
  /// In ar, this message translates to:
  /// **'استوديو تصوير الملابس'**
  String get clothingStudioTitle;

  /// No description provided for @clothingStudioSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'عزل الخلفية مجاناً على جهازك مع تحسين الإضاءة والحدة وحفظ PNG شفاف.'**
  String get clothingStudioSubtitle;

  /// No description provided for @studioFreeOnDeviceBadge.
  ///
  /// In ar, this message translates to:
  /// **'مجاني 100% على جهازك'**
  String get studioFreeOnDeviceBadge;

  /// No description provided for @studioItemTypeLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع القطعة'**
  String get studioItemTypeLabel;

  /// No description provided for @studioTypeTshirt.
  ///
  /// In ar, this message translates to:
  /// **'تيشيرت'**
  String get studioTypeTshirt;

  /// No description provided for @studioTypeShirt.
  ///
  /// In ar, this message translates to:
  /// **'قميص'**
  String get studioTypeShirt;

  /// No description provided for @studioTypeHoodie.
  ///
  /// In ar, this message translates to:
  /// **'هودي'**
  String get studioTypeHoodie;

  /// No description provided for @studioTypeJacket.
  ///
  /// In ar, this message translates to:
  /// **'جاكيت'**
  String get studioTypeJacket;

  /// No description provided for @studioTypePants.
  ///
  /// In ar, this message translates to:
  /// **'بنطلون'**
  String get studioTypePants;

  /// No description provided for @studioTypeJeans.
  ///
  /// In ar, this message translates to:
  /// **'جينز'**
  String get studioTypeJeans;

  /// No description provided for @studioTypeShoes.
  ///
  /// In ar, this message translates to:
  /// **'حذاء'**
  String get studioTypeShoes;

  /// No description provided for @studioTypeBag.
  ///
  /// In ar, this message translates to:
  /// **'شنطة'**
  String get studioTypeBag;

  /// No description provided for @studioTypeAccessory.
  ///
  /// In ar, this message translates to:
  /// **'إكسسوار'**
  String get studioTypeAccessory;

  /// No description provided for @studioStageLoading.
  ///
  /// In ar, this message translates to:
  /// **'بنجهز الصورة الأصلية بأمان...'**
  String get studioStageLoading;

  /// No description provided for @studioStageIsolating.
  ///
  /// In ar, this message translates to:
  /// **'بنعزل قطعة الملابس على الجهاز...'**
  String get studioStageIsolating;

  /// No description provided for @studioStageEnhancing.
  ///
  /// In ar, this message translates to:
  /// **'بنضبط الإضاءة والحدة وتفاصيل القماش...'**
  String get studioStageEnhancing;

  /// No description provided for @studioStageSaving.
  ///
  /// In ar, this message translates to:
  /// **'بنوسّط القطعة ونصدر صورة PNG شفافة...'**
  String get studioStageSaving;

  /// No description provided for @studioCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get studioCancel;

  /// No description provided for @studioRetry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get studioRetry;

  /// No description provided for @studioBeforeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الأصلية'**
  String get studioBeforeLabel;

  /// No description provided for @studioAfterLabel.
  ///
  /// In ar, this message translates to:
  /// **'صورة الاستوديو'**
  String get studioAfterLabel;

  /// No description provided for @studioWhiteBg.
  ///
  /// In ar, this message translates to:
  /// **'خلفية بيضاء'**
  String get studioWhiteBg;

  /// No description provided for @studioTransparentBg.
  ///
  /// In ar, this message translates to:
  /// **'خلفية شفافة'**
  String get studioTransparentBg;

  /// No description provided for @studioSavePng.
  ///
  /// In ar, this message translates to:
  /// **'حفظ PNG في الاستوديو'**
  String get studioSavePng;

  /// No description provided for @studioSavedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ صورة PNG عالية الجودة في معرض الاستوديو!'**
  String get studioSavedSuccess;

  /// No description provided for @studioAddToCloset.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى الدولاب'**
  String get studioAddToCloset;

  /// No description provided for @studioAddedToCloset.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة القطعة إلى دولابك!'**
  String get studioAddedToCloset;

  /// No description provided for @studioExportShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة / تصدير PNG'**
  String get studioExportShare;

  /// No description provided for @studioAiProEnhance.
  ///
  /// In ar, this message translates to:
  /// **'تحسين الذكاء السحابي (اختياري)'**
  String get studioAiProEnhance;

  /// No description provided for @studioAiProQuotaNote.
  ///
  /// In ar, this message translates to:
  /// **'توليد الصور بالذكاء الاصطناعي عبر Gemini يتطلب تفعيل الفوترة. نسختك المجانية عالية الجودة جاهزة للحفظ.'**
  String get studioAiProQuotaNote;

  /// No description provided for @studioGalleryTitle.
  ///
  /// In ar, this message translates to:
  /// **'معرض الاستوديو المحفوظ'**
  String get studioGalleryTitle;

  /// No description provided for @studioGalleryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد صور محفوظة بعد. التقط أو اختر أي قطعة ملابس بالاعلى.'**
  String get studioGalleryEmpty;

  /// No description provided for @studioDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'حذف هذه الصورة من معرض الاستوديو؟ صورتك الأصلية ستظل محفوظة ولن تتأثر.'**
  String get studioDeleteConfirm;

  /// No description provided for @studioLimitationNote.
  ///
  /// In ar, this message translates to:
  /// **'نصيحة: صوّر القطعة بمفردها على سطح أو بخلفية واضحة لأدق عزل مجاني على الجهاز.'**
  String get studioLimitationNote;

  /// No description provided for @tryAnotherOutfit.
  ///
  /// In ar, this message translates to:
  /// **'جرّب طقم تاني'**
  String get tryAnotherOutfit;

  /// No description provided for @needMoreClothesMale.
  ///
  /// In ar, this message translates to:
  /// **'أضف على الأقل تيشيرت أو قميص وبنطلون وحذاء عشان نقدر نبني لك طقم متكامل.'**
  String get needMoreClothesMale;

  /// No description provided for @genderLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع الحساب (الستايل)'**
  String get genderLabel;

  /// No description provided for @genderMale.
  ///
  /// In ar, this message translates to:
  /// **'ذكر (رجالي)'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In ar, this message translates to:
  /// **'أنثى (حريمي)'**
  String get genderFemale;

  /// No description provided for @genderPromptTitle.
  ///
  /// In ar, this message translates to:
  /// **'حدد نوع حسابك لتنسيق أدق'**
  String get genderPromptTitle;

  /// No description provided for @genderPromptSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختار رجالي أو حريمي عشان طقم ينسّق الملابس وفحص اللبس والقطع حسب ذوقك.'**
  String get genderPromptSubtitle;

  /// No description provided for @studioFilterLabel.
  ///
  /// In ar, this message translates to:
  /// **'فلاتر العزل والاستوديو'**
  String get studioFilterLabel;

  /// No description provided for @studioFilterNatural.
  ///
  /// In ar, this message translates to:
  /// **'أصلي'**
  String get studioFilterNatural;

  /// No description provided for @studioFilterStudioCrisp.
  ///
  /// In ar, this message translates to:
  /// **'استوديو ناصع'**
  String get studioFilterStudioCrisp;

  /// No description provided for @studioFilterWarm.
  ///
  /// In ar, this message translates to:
  /// **'دافئ'**
  String get studioFilterWarm;

  /// No description provided for @studioFilterCool.
  ///
  /// In ar, this message translates to:
  /// **'صافي'**
  String get studioFilterCool;

  /// No description provided for @studioFilterVibrant.
  ///
  /// In ar, this message translates to:
  /// **'ألوان زاهية'**
  String get studioFilterVibrant;

  /// No description provided for @studioFilterMatte.
  ///
  /// In ar, this message translates to:
  /// **'مطفي هادئ'**
  String get studioFilterMatte;

  /// No description provided for @studioBackdropLabel.
  ///
  /// In ar, this message translates to:
  /// **'خلفية الـ Composer'**
  String get studioBackdropLabel;

  /// No description provided for @studioBackdropCream.
  ///
  /// In ar, this message translates to:
  /// **'كريمي'**
  String get studioBackdropCream;

  /// No description provided for @studioBackdropStone.
  ///
  /// In ar, this message translates to:
  /// **'رمادي دافئ'**
  String get studioBackdropStone;

  /// No description provided for @studioShadowLabel.
  ///
  /// In ar, this message translates to:
  /// **'ظل ناعم'**
  String get studioShadowLabel;

  /// No description provided for @studioTypeDress.
  ///
  /// In ar, this message translates to:
  /// **'فستان'**
  String get studioTypeDress;

  /// No description provided for @studioTypeSkirt.
  ///
  /// In ar, this message translates to:
  /// **'جيبة'**
  String get studioTypeSkirt;

  /// No description provided for @outfitFilterLabel.
  ///
  /// In ar, this message translates to:
  /// **'فلتر إظهار الطقم'**
  String get outfitFilterLabel;

  /// No description provided for @outfitSavedToggle.
  ///
  /// In ar, this message translates to:
  /// **'الأطقم المحفوظة ({count})'**
  String outfitSavedToggle(int count);

  /// No description provided for @outfitLikeSave.
  ///
  /// In ar, this message translates to:
  /// **'عجبني • احفظه'**
  String get outfitLikeSave;

  /// No description provided for @outfitSharePng.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة صورة الطقم'**
  String get outfitSharePng;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
