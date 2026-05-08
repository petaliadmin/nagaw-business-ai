import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fr.dart';
import 'app_localizations_wo.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('fr'),
    Locale('wo')
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nagaw Business AI'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navChat.
  ///
  /// In fr, this message translates to:
  /// **'Chat IA'**
  String get navChat;

  /// No description provided for @navInvoices.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get navInvoices;

  /// No description provided for @navQuotes.
  ///
  /// In fr, this message translates to:
  /// **'Devis'**
  String get navQuotes;

  /// No description provided for @navProducts.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get navProducts;

  /// No description provided for @navCustomers.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get navCustomers;

  /// No description provided for @navSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get navSettings;

  /// No description provided for @actionConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get actionConfirm;

  /// No description provided for @actionEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get actionEdit;

  /// No description provided for @actionCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get actionSave;

  /// No description provided for @actionDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get actionDelete;

  /// No description provided for @actionAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get actionAdd;

  /// No description provided for @actionSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get actionSearch;

  /// No description provided for @actionLogout.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get actionLogout;

  /// No description provided for @actionRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get actionClose;

  /// No description provided for @actionSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get actionSend;

  /// No description provided for @actionShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get actionShare;

  /// No description provided for @actionDownload.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger'**
  String get actionDownload;

  /// No description provided for @commonLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get commonLoading;

  /// No description provided for @commonNoData.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée'**
  String get commonNoData;

  /// No description provided for @commonError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue'**
  String get commonError;

  /// No description provided for @commonNetworkError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur réseau. Vérifiez votre connexion.'**
  String get commonNetworkError;

  /// No description provided for @commonOk.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonYes.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get commonNo;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur\nNagaw Business'**
  String get authWelcomeTitle;

  /// No description provided for @authPhoneSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre numéro pour recevoir un code de vérification'**
  String get authPhoneSubtitle;

  /// No description provided for @authPhoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone'**
  String get authPhoneLabel;

  /// No description provided for @authPhoneHint.
  ///
  /// In fr, this message translates to:
  /// **'+221 77 000 00 00'**
  String get authPhoneHint;

  /// No description provided for @authPhoneInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Numéro invalide (ex: +221771234567)'**
  String get authPhoneInvalid;

  /// No description provided for @authSendCode.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get authSendCode;

  /// No description provided for @authPrivacyNote.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro est uniquement utilisé pour\nl\'authentification sécurisée.'**
  String get authPrivacyNote;

  /// No description provided for @authOtpTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérification'**
  String get authOtpTitle;

  /// No description provided for @authOtpSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le code envoyé au\n{phone}'**
  String authOtpSubtitle(String phone);

  /// No description provided for @authOtpVerify.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get authOtpVerify;

  /// No description provided for @authOtpResendIn.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code dans {seconds}s'**
  String authOtpResendIn(int seconds);

  /// No description provided for @authOtpResend.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code'**
  String get authOtpResend;

  /// No description provided for @authOtpResent.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau code envoyé.'**
  String get authOtpResent;

  /// No description provided for @authOtpInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect. Réessayez.'**
  String get authOtpInvalid;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageFr.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get settingsLanguageFr;

  /// No description provided for @settingsLanguageWo.
  ///
  /// In fr, this message translates to:
  /// **'Wolof'**
  String get settingsLanguageWo;

  /// No description provided for @settingsPreferredChannel.
  ///
  /// In fr, this message translates to:
  /// **'Canal préféré'**
  String get settingsPreferredChannel;

  /// No description provided for @settingsChannelWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get settingsChannelWhatsapp;

  /// No description provided for @settingsChannelEmail.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get settingsChannelEmail;

  /// No description provided for @settingsChannelSms.
  ///
  /// In fr, this message translates to:
  /// **'SMS'**
  String get settingsChannelSms;

  /// No description provided for @settingsBusinessLogo.
  ///
  /// In fr, this message translates to:
  /// **'Logo entreprise'**
  String get settingsBusinessLogo;

  /// No description provided for @settingsLogoUpload.
  ///
  /// In fr, this message translates to:
  /// **'Téléverser un logo'**
  String get settingsLogoUpload;

  /// No description provided for @settingsAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get settingsAccount;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get settingsDeleteAccount;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est irréversible. Confirmer ?'**
  String get settingsDeleteConfirm;

  /// No description provided for @settingsBiometric.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage biométrique'**
  String get settingsBiometric;

  /// No description provided for @settingsBiometricDesc.
  ///
  /// In fr, this message translates to:
  /// **'Demander l\'empreinte/le visage après 5 min en arrière-plan'**
  String get settingsBiometricDesc;

  /// No description provided for @settingsOfflineActions.
  ///
  /// In fr, this message translates to:
  /// **'Actions en attente'**
  String get settingsOfflineActions;

  /// No description provided for @settingsOfflineActionsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Voir les actions qui n\'ont pas pu être envoyées'**
  String get settingsOfflineActionsDesc;

  /// No description provided for @settingsClearCache.
  ///
  /// In fr, this message translates to:
  /// **'Effacer le cache local'**
  String get settingsClearCache;

  /// No description provided for @settingsClearCacheConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Effacer toutes les données en attente d\'envoi ?'**
  String get settingsClearCacheConfirm;

  /// No description provided for @settingsClearCacheSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Cache effacé'**
  String get settingsClearCacheSuccess;

  /// No description provided for @settingsDarkMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode sombre'**
  String get settingsDarkMode;

  /// No description provided for @settingsDarkModeDesc.
  ///
  /// In fr, this message translates to:
  /// **'Interface sombre, adaptée aux écrans plein soleil'**
  String get settingsDarkModeDesc;

  /// No description provided for @settingsNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsNotificationsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de paiement et rappels d\'échéances'**
  String get settingsNotificationsDesc;

  /// No description provided for @productsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get productsTitle;

  /// No description provided for @productsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit'**
  String get productsEmpty;

  /// No description provided for @productsSearchEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit trouvé'**
  String get productsSearchEmpty;

  /// No description provided for @productsAddNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau produit'**
  String get productsAddNew;

  /// No description provided for @productsFormEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le produit'**
  String get productsFormEdit;

  /// No description provided for @productsName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du produit'**
  String get productsName;

  /// No description provided for @productsNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Le nom est requis'**
  String get productsNameRequired;

  /// No description provided for @productsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description (optionnel)'**
  String get productsDescription;

  /// No description provided for @productsPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix (FCFA)'**
  String get productsPrice;

  /// No description provided for @productsPriceInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Prix invalide (ex : 5000)'**
  String get productsPriceInvalid;

  /// No description provided for @productsUnit.
  ///
  /// In fr, this message translates to:
  /// **'Unité'**
  String get productsUnit;

  /// No description provided for @productsStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get productsStock;

  /// No description provided for @productsSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un produit…'**
  String get productsSearchHint;

  /// No description provided for @invoicesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get invoicesTitle;

  /// No description provided for @invoicesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune facture'**
  String get invoicesEmpty;

  /// No description provided for @invoicesSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une facture…'**
  String get invoicesSearchHint;

  /// No description provided for @invoicesFilterStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get invoicesFilterStatus;

  /// No description provided for @invoicesFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get invoicesFilterAll;

  /// No description provided for @invoicesStatusDraft.
  ///
  /// In fr, this message translates to:
  /// **'Brouillon'**
  String get invoicesStatusDraft;

  /// No description provided for @invoicesStatusSent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée'**
  String get invoicesStatusSent;

  /// No description provided for @invoicesStatusPaid.
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get invoicesStatusPaid;

  /// No description provided for @invoicesStatusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get invoicesStatusCancelled;

  /// No description provided for @invoicesStatusOverdue.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get invoicesStatusOverdue;

  /// No description provided for @invoiceLineItems.
  ///
  /// In fr, this message translates to:
  /// **'Articles'**
  String get invoiceLineItems;

  /// No description provided for @invoiceMarkPaid.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme payée'**
  String get invoiceMarkPaid;

  /// No description provided for @invoiceCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la facture'**
  String get invoiceCancel;

  /// No description provided for @invoiceSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get invoiceSend;

  /// No description provided for @invoiceDownloadPdf.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger le PDF'**
  String get invoiceDownloadPdf;

  /// No description provided for @invoiceTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get invoiceTotal;

  /// No description provided for @invoiceCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get invoiceCustomer;

  /// No description provided for @invoiceDate.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get invoiceDate;

  /// No description provided for @invoiceDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Échéance'**
  String get invoiceDueDate;

  /// No description provided for @quotesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Devis'**
  String get quotesTitle;

  /// No description provided for @quotesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun devis'**
  String get quotesEmpty;

  /// No description provided for @quoteAccept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get quoteAccept;

  /// No description provided for @quoteReject.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get quoteReject;

  /// No description provided for @quoteConvertToInvoice.
  ///
  /// In fr, this message translates to:
  /// **'Convertir en facture'**
  String get quoteConvertToInvoice;

  /// No description provided for @customersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get customersTitle;

  /// No description provided for @customersEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client'**
  String get customersEmpty;

  /// No description provided for @customersSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un client…'**
  String get customersSearchHint;

  /// No description provided for @customersAddNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau client'**
  String get customersAddNew;

  /// No description provided for @customerName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get customerName;

  /// No description provided for @customerPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get customerPhone;

  /// No description provided for @customerEmail.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get customerEmail;

  /// No description provided for @chatTitle.
  ///
  /// In fr, this message translates to:
  /// **'Chat IA'**
  String get chatTitle;

  /// No description provided for @chatInputHint.
  ///
  /// In fr, this message translates to:
  /// **'Tapez votre message…'**
  String get chatInputHint;

  /// No description provided for @chatVoiceHint.
  ///
  /// In fr, this message translates to:
  /// **'Maintenez pour parler'**
  String get chatVoiceHint;

  /// No description provided for @chatWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour ! Je suis votre assistant Nagaw. Comment puis-je vous aider aujourd\'hui ?'**
  String get chatWelcome;

  /// No description provided for @chatThinking.
  ///
  /// In fr, this message translates to:
  /// **'Réflexion en cours…'**
  String get chatThinking;

  /// No description provided for @chatConfirmAction.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer l\'action ?'**
  String get chatConfirmAction;

  /// No description provided for @dashboardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord'**
  String get dashboardTitle;

  /// No description provided for @dashboardRevenue.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d\'affaires'**
  String get dashboardRevenue;

  /// No description provided for @dashboardInvoicesCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune facture} =1{1 facture} other{{count} factures}}'**
  String dashboardInvoicesCount(int count);

  /// No description provided for @dashboardCustomersCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun client} =1{1 client} other{{count} clients}}'**
  String dashboardCustomersCount(int count);

  /// No description provided for @dashboardRecentActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité récente'**
  String get dashboardRecentActivity;

  /// No description provided for @dashboardGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour 👋'**
  String get dashboardGreeting;

  /// No description provided for @dashboardOverview.
  ///
  /// In fr, this message translates to:
  /// **'Vue d\'ensemble'**
  String get dashboardOverview;

  /// No description provided for @dashboardSeeAll.
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get dashboardSeeAll;

  /// No description provided for @dashboardStatRevenue.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d\'affaires'**
  String get dashboardStatRevenue;

  /// No description provided for @dashboardStatInvoices.
  ///
  /// In fr, this message translates to:
  /// **'Factures'**
  String get dashboardStatInvoices;

  /// No description provided for @dashboardStatPaidInvoices.
  ///
  /// In fr, this message translates to:
  /// **'{count} payées'**
  String dashboardStatPaidInvoices(int count);

  /// No description provided for @dashboardStatPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get dashboardStatPending;

  /// No description provided for @dashboardStatPendingSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'factures'**
  String get dashboardStatPendingSubtitle;

  /// No description provided for @dashboardStatCustomers.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get dashboardStatCustomers;

  /// No description provided for @dashboardStatTotal.
  ///
  /// In fr, this message translates to:
  /// **'total'**
  String get dashboardStatTotal;

  /// No description provided for @dashboardGrowthMonth.
  ///
  /// In fr, this message translates to:
  /// **'{percent}% ce mois'**
  String dashboardGrowthMonth(String percent);

  /// No description provided for @dashboardEmptyActivity.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité récente'**
  String get dashboardEmptyActivity;

  /// No description provided for @dashboardActivityError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l\'activité'**
  String get dashboardActivityError;

  /// No description provided for @dashboardAiBannerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Parlez à votre assistant IA'**
  String get dashboardAiBannerTitle;

  /// No description provided for @dashboardAiBannerSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Créez des factures, cherchez des clients…'**
  String get dashboardAiBannerSubtitle;

  /// No description provided for @dashboardMerchantFallback.
  ///
  /// In fr, this message translates to:
  /// **'Marchand'**
  String get dashboardMerchantFallback;

  /// No description provided for @offlineActionsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Actions en attente'**
  String get offlineActionsTitle;

  /// No description provided for @offlineActionsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune action en attente'**
  String get offlineActionsEmpty;

  /// No description provided for @offlineActionsRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get offlineActionsRetry;

  /// No description provided for @offlineActionsDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get offlineActionsDelete;

  /// No description provided for @offlineActionsDeadLetter.
  ///
  /// In fr, this message translates to:
  /// **'Échouées (file morte)'**
  String get offlineActionsDeadLetter;

  /// No description provided for @offlineActionsAttempts.
  ///
  /// In fr, this message translates to:
  /// **'Tentatives : {attempts}'**
  String offlineActionsAttempts(int attempts);

  /// No description provided for @currencyXof.
  ///
  /// In fr, this message translates to:
  /// **'FCFA'**
  String get currencyXof;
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
      <String>['fr', 'wo'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fr':
      return AppLocalizationsFr();
    case 'wo':
      return AppLocalizationsWo();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
