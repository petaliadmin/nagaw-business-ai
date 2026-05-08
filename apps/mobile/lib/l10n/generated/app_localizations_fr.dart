// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Nagaw Business AI';

  @override
  String get navHome => 'Accueil';

  @override
  String get navChat => 'Chat IA';

  @override
  String get navInvoices => 'Factures';

  @override
  String get navQuotes => 'Devis';

  @override
  String get navProducts => 'Produits';

  @override
  String get navCustomers => 'Clients';

  @override
  String get navSettings => 'Réglages';

  @override
  String get actionConfirm => 'Confirmer';

  @override
  String get actionEdit => 'Modifier';

  @override
  String get actionCancel => 'Annuler';

  @override
  String get actionSave => 'Enregistrer';

  @override
  String get actionDelete => 'Supprimer';

  @override
  String get actionAdd => 'Ajouter';

  @override
  String get actionSearch => 'Rechercher';

  @override
  String get actionLogout => 'Se déconnecter';

  @override
  String get actionRetry => 'Réessayer';

  @override
  String get actionClose => 'Fermer';

  @override
  String get actionSend => 'Envoyer';

  @override
  String get actionShare => 'Partager';

  @override
  String get actionDownload => 'Télécharger';

  @override
  String get commonLoading => 'Chargement…';

  @override
  String get commonNoData => 'Aucune donnée';

  @override
  String get commonError => 'Une erreur est survenue';

  @override
  String get commonNetworkError => 'Erreur réseau. Vérifiez votre connexion.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNo => 'Non';

  @override
  String get authWelcomeTitle => 'Bienvenue sur\nNagaw Business';

  @override
  String get authPhoneSubtitle =>
      'Entrez votre numéro pour recevoir un code de vérification';

  @override
  String get authPhoneLabel => 'Numéro de téléphone';

  @override
  String get authPhoneHint => '+221 77 000 00 00';

  @override
  String get authPhoneInvalid => 'Numéro invalide (ex: +221771234567)';

  @override
  String get authSendCode => 'Envoyer le code';

  @override
  String get authPrivacyNote =>
      'Votre numéro est uniquement utilisé pour\nl\'authentification sécurisée.';

  @override
  String get authOtpTitle => 'Vérification';

  @override
  String authOtpSubtitle(String phone) {
    return 'Entrez le code envoyé au\n$phone';
  }

  @override
  String get authOtpVerify => 'Vérifier';

  @override
  String authOtpResendIn(int seconds) {
    return 'Renvoyer le code dans ${seconds}s';
  }

  @override
  String get authOtpResend => 'Renvoyer le code';

  @override
  String get authOtpResent => 'Nouveau code envoyé.';

  @override
  String get authOtpInvalid => 'Code incorrect. Réessayez.';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageFr => 'Français';

  @override
  String get settingsLanguageWo => 'Wolof';

  @override
  String get settingsPreferredChannel => 'Canal préféré';

  @override
  String get settingsChannelWhatsapp => 'WhatsApp';

  @override
  String get settingsChannelEmail => 'Email';

  @override
  String get settingsChannelSms => 'SMS';

  @override
  String get settingsBusinessLogo => 'Logo entreprise';

  @override
  String get settingsLogoUpload => 'Téléverser un logo';

  @override
  String get settingsAccount => 'Compte';

  @override
  String get settingsDeleteAccount => 'Supprimer mon compte';

  @override
  String get settingsDeleteConfirm =>
      'Cette action est irréversible. Confirmer ?';

  @override
  String get settingsBiometric => 'Verrouillage biométrique';

  @override
  String get settingsBiometricDesc =>
      'Demander l\'empreinte/le visage après 5 min en arrière-plan';

  @override
  String get settingsOfflineActions => 'Actions en attente';

  @override
  String get settingsOfflineActionsDesc =>
      'Voir les actions qui n\'ont pas pu être envoyées';

  @override
  String get settingsClearCache => 'Effacer le cache local';

  @override
  String get settingsClearCacheConfirm =>
      'Effacer toutes les données en attente d\'envoi ?';

  @override
  String get settingsClearCacheSuccess => 'Cache effacé';

  @override
  String get settingsDarkMode => 'Mode sombre';

  @override
  String get settingsDarkModeDesc =>
      'Interface sombre, adaptée aux écrans plein soleil';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationsDesc =>
      'Alertes de paiement et rappels d\'échéances';

  @override
  String get productsTitle => 'Produits';

  @override
  String get productsEmpty => 'Aucun produit';

  @override
  String get productsSearchEmpty => 'Aucun produit trouvé';

  @override
  String get productsAddNew => 'Nouveau produit';

  @override
  String get productsFormEdit => 'Modifier le produit';

  @override
  String get productsName => 'Nom du produit';

  @override
  String get productsNameRequired => 'Le nom est requis';

  @override
  String get productsDescription => 'Description (optionnel)';

  @override
  String get productsPrice => 'Prix (FCFA)';

  @override
  String get productsPriceInvalid => 'Prix invalide (ex : 5000)';

  @override
  String get productsUnit => 'Unité';

  @override
  String get productsStock => 'Stock';

  @override
  String get productsSearchHint => 'Rechercher un produit…';

  @override
  String get invoicesTitle => 'Factures';

  @override
  String get invoicesEmpty => 'Aucune facture';

  @override
  String get invoicesSearchHint => 'Rechercher une facture…';

  @override
  String get invoicesFilterStatus => 'Statut';

  @override
  String get invoicesFilterAll => 'Tous';

  @override
  String get invoicesStatusDraft => 'Brouillon';

  @override
  String get invoicesStatusSent => 'Envoyée';

  @override
  String get invoicesStatusPaid => 'Payée';

  @override
  String get invoicesStatusCancelled => 'Annulée';

  @override
  String get invoicesStatusOverdue => 'En retard';

  @override
  String get invoiceLineItems => 'Articles';

  @override
  String get invoiceMarkPaid => 'Marquer comme payée';

  @override
  String get invoiceCancel => 'Annuler la facture';

  @override
  String get invoiceSend => 'Envoyer';

  @override
  String get invoiceDownloadPdf => 'Télécharger le PDF';

  @override
  String get invoiceTotal => 'Total';

  @override
  String get invoiceCustomer => 'Client';

  @override
  String get invoiceDate => 'Date';

  @override
  String get invoiceDueDate => 'Échéance';

  @override
  String get quotesTitle => 'Devis';

  @override
  String get quotesEmpty => 'Aucun devis';

  @override
  String get quoteAccept => 'Accepter';

  @override
  String get quoteReject => 'Refuser';

  @override
  String get quoteConvertToInvoice => 'Convertir en facture';

  @override
  String get customersTitle => 'Clients';

  @override
  String get customersEmpty => 'Aucun client';

  @override
  String get customersSearchHint => 'Rechercher un client…';

  @override
  String get customersAddNew => 'Nouveau client';

  @override
  String get customerName => 'Nom';

  @override
  String get customerPhone => 'Téléphone';

  @override
  String get customerEmail => 'Email';

  @override
  String get chatTitle => 'Chat IA';

  @override
  String get chatInputHint => 'Tapez votre message…';

  @override
  String get chatVoiceHint => 'Maintenez pour parler';

  @override
  String get chatWelcome =>
      'Bonjour ! Je suis votre assistant Nagaw. Comment puis-je vous aider aujourd\'hui ?';

  @override
  String get chatThinking => 'Réflexion en cours…';

  @override
  String get chatConfirmAction => 'Confirmer l\'action ?';

  @override
  String get dashboardTitle => 'Tableau de bord';

  @override
  String get dashboardRevenue => 'Chiffre d\'affaires';

  @override
  String dashboardInvoicesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count factures',
      one: '1 facture',
      zero: 'Aucune facture',
    );
    return '$_temp0';
  }

  @override
  String dashboardCustomersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clients',
      one: '1 client',
      zero: 'Aucun client',
    );
    return '$_temp0';
  }

  @override
  String get dashboardRecentActivity => 'Activité récente';

  @override
  String get dashboardGreeting => 'Bonjour 👋';

  @override
  String get dashboardOverview => 'Vue d\'ensemble';

  @override
  String get dashboardSeeAll => 'Voir tout';

  @override
  String get dashboardStatRevenue => 'Chiffre d\'affaires';

  @override
  String get dashboardStatInvoices => 'Factures';

  @override
  String dashboardStatPaidInvoices(int count) {
    return '$count payées';
  }

  @override
  String get dashboardStatPending => 'En attente';

  @override
  String get dashboardStatPendingSubtitle => 'factures';

  @override
  String get dashboardStatCustomers => 'Clients';

  @override
  String get dashboardStatTotal => 'total';

  @override
  String dashboardGrowthMonth(String percent) {
    return '$percent% ce mois';
  }

  @override
  String get dashboardEmptyActivity => 'Aucune activité récente';

  @override
  String get dashboardActivityError => 'Impossible de charger l\'activité';

  @override
  String get dashboardAiBannerTitle => 'Parlez à votre assistant IA';

  @override
  String get dashboardAiBannerSubtitle =>
      'Créez des factures, cherchez des clients…';

  @override
  String get dashboardMerchantFallback => 'Marchand';

  @override
  String get offlineActionsTitle => 'Actions en attente';

  @override
  String get offlineActionsEmpty => 'Aucune action en attente';

  @override
  String get offlineActionsRetry => 'Réessayer';

  @override
  String get offlineActionsDelete => 'Supprimer';

  @override
  String get offlineActionsDeadLetter => 'Échouées (file morte)';

  @override
  String offlineActionsAttempts(int attempts) {
    return 'Tentatives : $attempts';
  }

  @override
  String get currencyXof => 'FCFA';
}
