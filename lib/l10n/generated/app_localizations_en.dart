// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FinSync';

  @override
  String get loginTitle => 'Sign In';

  @override
  String get loginEmailLabel => 'Email';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginSignInButton => 'Sign In';

  @override
  String get loginGoogleButton => 'Sign in with Google';

  @override
  String get loginGuestButton => 'Continue as Guest';

  @override
  String get loginSecurityNote =>
      'TLS 1.2+ enforced · Certificate pinned · Secrets in Keychain';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String dashboardGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get dashboardSubtitle => 'Your financial overview';

  @override
  String get dashboardTotalBalance => 'Total Balance';

  @override
  String get dashboardSend => 'Send';

  @override
  String get dashboardReceive => 'Receive';

  @override
  String get dashboardHistory => 'History';

  @override
  String get dashboardMore => 'More';

  @override
  String get dashboardRecentTransactions => 'Recent Transactions';

  @override
  String get dashboardSeeAll => 'See all';

  @override
  String get transactionsTitle => 'Transactions';

  @override
  String get transactionsEmpty => 'No transactions yet';

  @override
  String get transactionsAllLoaded => 'All transactions loaded';

  @override
  String get syncStatusPending => 'PENDING';

  @override
  String get syncStatusSyncing => 'SYNCING';

  @override
  String get syncStatusSynced => 'SYNCED';

  @override
  String get syncStatusConflict => 'CONFLICT';

  @override
  String get syncStatusFailed => 'FAILED';

  @override
  String get conflictTitle => 'Sync Conflict';

  @override
  String get conflictSubtitle =>
      'This transaction was modified on another device';

  @override
  String get conflictKeepMine => 'Keep Mine';

  @override
  String get conflictAcceptServer => 'Accept Server';

  @override
  String get conflictYourVersion => 'Your version';

  @override
  String get conflictServerVersion => 'Server version';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsDarkMode => 'Dark Mode';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsChangePin => 'Change PIN';

  @override
  String get settingsBiometric => 'Biometric Authentication';

  @override
  String get settingsDeveloper => 'Developer';

  @override
  String get settingsPerfOverlay => 'Performance Overlay';

  @override
  String get settingsPerfOverlayDesc => 'Show FPS and GPU raster time';

  @override
  String get settingsIsolate => 'Use Isolate for Compute';

  @override
  String get settingsIsolateDesc => 'Toggle main-thread vs background isolate';

  @override
  String get settingsOptimized => 'Optimized Rendering';

  @override
  String get settingsOptimizedDesc => 'BlocSelector + RepaintBoundary';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'App Version';

  @override
  String get settingsSignOut => 'Sign Out';

  @override
  String get pinSetupTitle => 'Set up PIN';

  @override
  String get pinSetupSubtitle => 'Create a 6-digit PIN to secure your wallet';

  @override
  String get pinConfirmTitle => 'Confirm PIN';

  @override
  String get pinEnterTitle => 'Enter PIN';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'No internet connection';

  @override
  String get errorAuth => 'Authentication failed';

  @override
  String get currencyNGN => '₦';

  @override
  String currencyFormatAmount(String symbol, String amount) {
    return '$symbol$amount';
  }
}
