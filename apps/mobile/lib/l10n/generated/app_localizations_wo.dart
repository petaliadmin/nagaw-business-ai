// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Wolof (`wo`).
class AppLocalizationsWo extends AppLocalizations {
  AppLocalizationsWo([String locale = 'wo']) : super(locale);

  @override
  String get appTitle => 'Nagaw Business AI';

  @override
  String get navHome => 'Kër';

  @override
  String get navChat => 'Waxtaan AI';

  @override
  String get navInvoices => 'Fakturey';

  @override
  String get navQuotes => 'Devis';

  @override
  String get navProducts => 'Mbinde';

  @override
  String get navCustomers => 'Kiliyaan';

  @override
  String get navSettings => 'Tëraange';

  @override
  String get actionConfirm => 'Wóoral';

  @override
  String get actionEdit => 'Soppi';

  @override
  String get actionCancel => 'Bàyyi';

  @override
  String get actionSave => 'Denc';

  @override
  String get actionDelete => 'Far';

  @override
  String get actionAdd => 'Yokk';

  @override
  String get actionSearch => 'Wut';

  @override
  String get actionLogout => 'Génn';

  @override
  String get actionRetry => 'Jéemaat';

  @override
  String get actionClose => 'Tëj';

  @override
  String get actionSend => 'Yónnee';

  @override
  String get actionShare => 'Séddoo';

  @override
  String get actionDownload => 'Yóbbu';

  @override
  String get commonLoading => 'Yéeg…';

  @override
  String get commonNoData => 'Dara amul';

  @override
  String get commonError => 'Am na njuumte';

  @override
  String get commonNetworkError => 'Réseau bañ na. Saytul sa konektasiyon.';

  @override
  String get commonOk => 'Baax na';

  @override
  String get commonYes => 'Waaw';

  @override
  String get commonNo => 'Déedéet';

  @override
  String get authWelcomeTitle => 'Dalal jàmm ci\nNagaw Business';

  @override
  String get authPhoneSubtitle => 'Bind sa nimero ngir jot kód bu wéeral';

  @override
  String get authPhoneLabel => 'Nimero telefon';

  @override
  String get authPhoneHint => '+221 77 000 00 00';

  @override
  String get authPhoneInvalid => 'Nimero baaxul (misaal: +221771234567)';

  @override
  String get authSendCode => 'Yónnee kód bi';

  @override
  String get authPrivacyNote =>
      'Sa nimero du jëfandikoo ku dul\nci wéeral kuy dugg.';

  @override
  String get authOtpTitle => 'Wóoral';

  @override
  String authOtpSubtitle(String phone) {
    return 'Bind kód bi ñu yónne ci\n$phone';
  }

  @override
  String get authOtpVerify => 'Wóoral';

  @override
  String authOtpResendIn(int seconds) {
    return 'Yónnaat kód ci ${seconds}s';
  }

  @override
  String get authOtpResend => 'Yónnaat kód bi';

  @override
  String get authOtpResent => 'Kód bu bees yónni nañu.';

  @override
  String get authOtpInvalid => 'Kód baaxul. Jéemaat.';

  @override
  String get settingsTitle => 'Tëraange';

  @override
  String get settingsLanguage => 'Làkk';

  @override
  String get settingsLanguageFr => 'Faraase';

  @override
  String get settingsLanguageWo => 'Wolof';

  @override
  String get settingsPreferredChannel => 'Yoon wu nga gënal';

  @override
  String get settingsChannelWhatsapp => 'WhatsApp';

  @override
  String get settingsChannelEmail => 'Email';

  @override
  String get settingsChannelSms => 'SMS';

  @override
  String get settingsBusinessLogo => 'Logo bés';

  @override
  String get settingsLogoUpload => 'Yónnee logo';

  @override
  String get settingsAccount => 'Sa kont';

  @override
  String get settingsDeleteAccount => 'Far sa kont';

  @override
  String get settingsDeleteConfirm => 'Bii jëf du tukki. Wóoral?';

  @override
  String get settingsBiometric => 'Tëj ak biométrie';

  @override
  String get settingsBiometricDesc =>
      'Laaj baaraam/kanam su appli bi nekkee 5 simili ci ginnaaw';

  @override
  String get settingsOfflineActions => 'Jëf yi xaar';

  @override
  String get settingsOfflineActionsDesc => 'Gis jëf yi mënul ñów yónnee';

  @override
  String get settingsClearCache => 'Far cache bu lokaal';

  @override
  String get settingsClearCacheConfirm =>
      'Far lépp jëf yi xaar bu ñu yónneewul ?';

  @override
  String get settingsClearCacheSuccess => 'Cache far nañu';

  @override
  String get settingsDarkMode => 'Yoon wu nielu';

  @override
  String get settingsDarkModeDesc => 'Interface wu nielu, baax na fu jant am';

  @override
  String get settingsNotifications => 'Xibaaral';

  @override
  String get settingsNotificationsDesc => 'Xibaaral bu fey ak bës bu jeex';

  @override
  String get productsTitle => 'Mbinde';

  @override
  String get productsEmpty => 'Mbinde amul';

  @override
  String get productsSearchEmpty => 'Mbind amul mu dëkk';

  @override
  String get productsAddNew => 'Mbind bu bees';

  @override
  String get productsFormEdit => 'Soppi mbind';

  @override
  String get productsName => 'Tur mbind';

  @override
  String get productsNameRequired => 'Tur mi dafay waajib';

  @override
  String get productsDescription => 'Xeex (yépp du waajib)';

  @override
  String get productsPrice => 'Njëg (FCFA)';

  @override
  String get productsPriceInvalid => 'Njëg baaxul (misaal : 5000)';

  @override
  String get productsUnit => 'Yoon';

  @override
  String get productsStock => 'Mbas';

  @override
  String get productsSearchHint => 'Wut mbind…';

  @override
  String get invoicesTitle => 'Fakturey';

  @override
  String get invoicesEmpty => 'Faktur amul';

  @override
  String get invoicesSearchHint => 'Wut faktur…';

  @override
  String get invoicesFilterStatus => 'Atum';

  @override
  String get invoicesFilterAll => 'Lépp';

  @override
  String get invoicesStatusDraft => 'Tëggin';

  @override
  String get invoicesStatusSent => 'Yónni nañu';

  @override
  String get invoicesStatusPaid => 'Fey nañu';

  @override
  String get invoicesStatusCancelled => 'Bàyyi nañu';

  @override
  String get invoicesStatusOverdue => 'Mu jeex';

  @override
  String get invoiceLineItems => 'Xam-xam yi';

  @override
  String get invoiceMarkPaid => 'Tëdd ne fey nañu';

  @override
  String get invoiceCancel => 'Bàyyi faktur bi';

  @override
  String get invoiceSend => 'Yónnee';

  @override
  String get invoiceDownloadPdf => 'Yóbbu PDF';

  @override
  String get invoiceTotal => 'Lépp';

  @override
  String get invoiceCustomer => 'Kiliyaan';

  @override
  String get invoiceDate => 'Bés';

  @override
  String get invoiceDueDate => 'Bés bu jeex';

  @override
  String get quotesTitle => 'Devis';

  @override
  String get quotesEmpty => 'Devis amul';

  @override
  String get quoteAccept => 'Nangu';

  @override
  String get quoteReject => 'Bañ';

  @override
  String get quoteConvertToInvoice => 'Soppi ci faktur';

  @override
  String get customersTitle => 'Kiliyaan';

  @override
  String get customersEmpty => 'Kiliyaan amul';

  @override
  String get customersSearchHint => 'Wut kiliyaan…';

  @override
  String get customersAddNew => 'Kiliyaan bu bees';

  @override
  String get customerName => 'Tur';

  @override
  String get customerPhone => 'Telefon';

  @override
  String get customerEmail => 'Email';

  @override
  String get chatTitle => 'Waxtaan AI';

  @override
  String get chatInputHint => 'Bind sa bataaxal…';

  @override
  String get chatVoiceHint => 'Téye ngir wax';

  @override
  String get chatWelcome =>
      'Asalaa maalekum! Maa ngi sa jaaykat Nagaw. Naka laay la dimbali tey ?';

  @override
  String get chatThinking => 'Maa ngi xalaat…';

  @override
  String get chatConfirmAction => 'Wóoral jëf bi ?';

  @override
  String get dashboardTitle => 'Tablo bi';

  @override
  String get dashboardRevenue => 'Xaalis bu ñëw';

  @override
  String dashboardInvoicesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count faktur',
      one: '1 faktur',
      zero: 'Faktur amul',
    );
    return '$_temp0';
  }

  @override
  String dashboardCustomersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kiliyaan',
      one: '1 kiliyaan',
      zero: 'Kiliyaan amul',
    );
    return '$_temp0';
  }

  @override
  String get dashboardRecentActivity => 'Jëf yi mujj';

  @override
  String get dashboardGreeting => 'Asalaa maalekum 👋';

  @override
  String get dashboardOverview => 'Gis bu mat';

  @override
  String get dashboardSeeAll => 'Gis lépp';

  @override
  String get dashboardStatRevenue => 'Xaalis bu ñëw';

  @override
  String get dashboardStatInvoices => 'Faktur';

  @override
  String dashboardStatPaidInvoices(int count) {
    return '$count fey nañu';
  }

  @override
  String get dashboardStatPending => 'Ñu xaar';

  @override
  String get dashboardStatPendingSubtitle => 'faktur';

  @override
  String get dashboardStatCustomers => 'Kiliyaan';

  @override
  String get dashboardStatTotal => 'lépp';

  @override
  String dashboardGrowthMonth(String percent) {
    return '$percent% ci weer wii';
  }

  @override
  String get dashboardEmptyActivity => 'Amul jëf bu mujj';

  @override
  String get dashboardActivityError => 'Mënul jële jëf yi';

  @override
  String get dashboardAiBannerTitle => 'Wax ak sa jaaykat AI';

  @override
  String get dashboardAiBannerSubtitle => 'Defar faktur, wut kiliyaan…';

  @override
  String get dashboardMerchantFallback => 'Jaaykat';

  @override
  String get offlineActionsTitle => 'Jëf yi xaar';

  @override
  String get offlineActionsEmpty => 'Amul jëf bu xaar';

  @override
  String get offlineActionsRetry => 'Jéemaat';

  @override
  String get offlineActionsDelete => 'Far';

  @override
  String get offlineActionsDeadLetter => 'Yi mënu (file mu dee)';

  @override
  String offlineActionsAttempts(int attempts) {
    return 'Jéemoo : $attempts';
  }

  @override
  String get currencyXof => 'FCFA';
}
