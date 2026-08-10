// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فين سينك';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginEmailLabel => 'البريد الإلكتروني';

  @override
  String get loginPasswordLabel => 'كلمة المرور';

  @override
  String get loginSignInButton => 'تسجيل الدخول';

  @override
  String get loginGoogleButton => 'تسجيل الدخول بواسطة جوجل';

  @override
  String get loginGuestButton => 'المتابعة كضيف';

  @override
  String get loginSecurityNote =>
      'TLS 1.2+ مفعّل · شهادة مثبتة · الأسرار في سلسلة المفاتيح';

  @override
  String get dashboardTitle => 'لوحة التحكم';

  @override
  String dashboardGreeting(String name) {
    return 'مرحباً، $name';
  }

  @override
  String get dashboardSubtitle => 'نظرتك المالية العامة';

  @override
  String get dashboardTotalBalance => 'الرصيد الإجمالي';

  @override
  String get dashboardSend => 'إرسال';

  @override
  String get dashboardReceive => 'استقبال';

  @override
  String get dashboardHistory => 'السجل';

  @override
  String get dashboardMore => 'المزيد';

  @override
  String get dashboardRecentTransactions => 'المعاملات الأخيرة';

  @override
  String get dashboardSeeAll => 'عرض الكل';

  @override
  String get transactionsTitle => 'المعاملات';

  @override
  String get transactionsEmpty => 'لا توجد معاملات بعد';

  @override
  String get transactionsAllLoaded => 'تم تحميل جميع المعاملات';

  @override
  String get syncStatusPending => 'قيد الانتظار';

  @override
  String get syncStatusSyncing => 'جاري المزامنة';

  @override
  String get syncStatusSynced => 'تمت المزامنة';

  @override
  String get syncStatusConflict => 'تعارض';

  @override
  String get syncStatusFailed => 'فشل';

  @override
  String get conflictTitle => 'تعارض في المزامنة';

  @override
  String get conflictSubtitle => 'تم تعديل هذه المعاملة على جهاز آخر';

  @override
  String get conflictKeepMine => 'الاحتفاظ بنسختي';

  @override
  String get conflictAcceptServer => 'قبول نسخة الخادم';

  @override
  String get conflictYourVersion => 'نسختك';

  @override
  String get conflictServerVersion => 'نسخة الخادم';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsDarkMode => 'الوضع الداكن';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsSecurity => 'الأمان';

  @override
  String get settingsChangePin => 'تغيير رمز PIN';

  @override
  String get settingsBiometric => 'المصادقة البيومترية';

  @override
  String get settingsDeveloper => 'المطوّر';

  @override
  String get settingsPerfOverlay => 'شاشة الأداء';

  @override
  String get settingsPerfOverlayDesc => 'عرض معدل الإطارات ووقت معالجة GPU';

  @override
  String get settingsIsolate => 'استخدام Isolate للحساب';

  @override
  String get settingsIsolateDesc =>
      'التبديل بين الخيط الرئيسي و Isolate في الخلفية';

  @override
  String get settingsOptimized => 'العرض المُحسّن';

  @override
  String get settingsOptimizedDesc => 'BlocSelector + RepaintBoundary';

  @override
  String get settingsAbout => 'حول التطبيق';

  @override
  String get settingsVersion => 'إصدار التطبيق';

  @override
  String get settingsSignOut => 'تسجيل الخروج';

  @override
  String get pinSetupTitle => 'إعداد رمز PIN';

  @override
  String get pinSetupSubtitle => 'أنشئ رمز PIN مكوّن من ٦ أرقام لتأمين محفظتك';

  @override
  String get pinConfirmTitle => 'تأكيد رمز PIN';

  @override
  String get pinEnterTitle => 'أدخل رمز PIN';

  @override
  String get errorGeneric => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get errorNetwork => 'لا يوجد اتصال بالإنترنت';

  @override
  String get errorAuth => 'فشل المصادقة';

  @override
  String get currencyNGN => '₦';

  @override
  String currencyFormatAmount(String symbol, String amount) {
    return '$symbol$amount';
  }
}
