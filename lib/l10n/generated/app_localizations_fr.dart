// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'FinSync';

  @override
  String get loginTitle => 'Connexion';

  @override
  String get loginEmailLabel => 'E-mail';

  @override
  String get loginPasswordLabel => 'Mot de passe';

  @override
  String get loginSignInButton => 'Se connecter';

  @override
  String get loginGoogleButton => 'Se connecter avec Google';

  @override
  String get loginGuestButton => 'Continuer en tant qu\'invité';

  @override
  String get loginSecurityNote =>
      'TLS 1.2+ appliqué · Certificat épinglé · Secrets dans le trousseau';

  @override
  String get dashboardTitle => 'Tableau de bord';

  @override
  String dashboardGreeting(String name) {
    return 'Bonjour, $name';
  }

  @override
  String get dashboardSubtitle => 'Votre aperçu financier';

  @override
  String get dashboardTotalBalance => 'Solde total';

  @override
  String get dashboardSend => 'Envoyer';

  @override
  String get dashboardReceive => 'Recevoir';

  @override
  String get dashboardHistory => 'Historique';

  @override
  String get dashboardMore => 'Plus';

  @override
  String get dashboardRecentTransactions => 'Transactions récentes';

  @override
  String get dashboardSeeAll => 'Voir tout';

  @override
  String get transactionsTitle => 'Transactions';

  @override
  String get transactionsEmpty => 'Aucune transaction pour le moment';

  @override
  String get transactionsAllLoaded => 'Toutes les transactions chargées';

  @override
  String get syncStatusPending => 'EN ATTENTE';

  @override
  String get syncStatusSyncing => 'SYNCHRONISATION';

  @override
  String get syncStatusSynced => 'SYNCHRONISÉ';

  @override
  String get syncStatusConflict => 'CONFLIT';

  @override
  String get syncStatusFailed => 'ÉCHOUÉ';

  @override
  String get conflictTitle => 'Conflit de synchronisation';

  @override
  String get conflictSubtitle =>
      'Cette transaction a été modifiée sur un autre appareil';

  @override
  String get conflictKeepMine => 'Garder le mien';

  @override
  String get conflictAcceptServer => 'Accepter le serveur';

  @override
  String get conflictYourVersion => 'Votre version';

  @override
  String get conflictServerVersion => 'Version du serveur';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsDarkMode => 'Mode sombre';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsSecurity => 'Sécurité';

  @override
  String get settingsChangePin => 'Changer le PIN';

  @override
  String get settingsBiometric => 'Authentification biométrique';

  @override
  String get settingsDeveloper => 'Développeur';

  @override
  String get settingsPerfOverlay => 'Superposition de performance';

  @override
  String get settingsPerfOverlayDesc =>
      'Afficher FPS et temps de rastérisation GPU';

  @override
  String get settingsIsolate => 'Utiliser Isolate pour le calcul';

  @override
  String get settingsIsolateDesc =>
      'Basculer entre thread principal et isolate en arrière-plan';

  @override
  String get settingsOptimized => 'Rendu optimisé';

  @override
  String get settingsOptimizedDesc => 'BlocSelector + RepaintBoundary';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsVersion => 'Version de l\'application';

  @override
  String get settingsSignOut => 'Se déconnecter';

  @override
  String get pinSetupTitle => 'Configurer le PIN';

  @override
  String get pinSetupSubtitle =>
      'Créez un PIN à 6 chiffres pour sécuriser votre portefeuille';

  @override
  String get pinConfirmTitle => 'Confirmer le PIN';

  @override
  String get pinEnterTitle => 'Entrer le PIN';

  @override
  String get errorGeneric => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get errorNetwork => 'Pas de connexion Internet';

  @override
  String get errorAuth => 'Échec de l\'authentification';

  @override
  String get currencyNGN => '₦';

  @override
  String currencyFormatAmount(String symbol, String amount) {
    return '$symbol$amount';
  }
}
