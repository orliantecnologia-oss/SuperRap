import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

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
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'SuperRap Smart Market'**
  String get appTitle;

  /// No description provided for @brandSuper.
  ///
  /// In pt, this message translates to:
  /// **'SUPER'**
  String get brandSuper;

  /// No description provided for @brandRap.
  ///
  /// In pt, this message translates to:
  /// **'RAP'**
  String get brandRap;

  /// No description provided for @brandSmartMarket.
  ///
  /// In pt, this message translates to:
  /// **'SMART MARKET'**
  String get brandSmartMarket;

  /// No description provided for @tagline.
  ///
  /// In pt, this message translates to:
  /// **'Seu supermercado entende o que você precisa.'**
  String get tagline;

  /// No description provided for @onboardingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Comprar ficou mais inteligente.'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Encontre ofertas que fazem sentido, organize suas compras e receba sugestões no momento certo.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingBenefit1.
  ///
  /// In pt, this message translates to:
  /// **'Ofertas para você.'**
  String get onboardingBenefit1;

  /// No description provided for @onboardingBenefit2.
  ///
  /// In pt, this message translates to:
  /// **'Sua próxima compra.'**
  String get onboardingBenefit2;

  /// No description provided for @onboardingBenefit3.
  ///
  /// In pt, this message translates to:
  /// **'Mais economia no dia a dia.'**
  String get onboardingBenefit3;

  /// No description provided for @getStarted.
  ///
  /// In pt, this message translates to:
  /// **'Começar agora'**
  String get getStarted;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In pt, this message translates to:
  /// **'Já tenho uma conta'**
  String get alreadyHaveAccount;

  /// No description provided for @loginTitle.
  ///
  /// In pt, this message translates to:
  /// **'Bom ter você por aqui!'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Entre para aproveitar uma experiência de compras mais inteligente.'**
  String get loginSubtitle;

  /// No description provided for @phoneOrEmail.
  ///
  /// In pt, this message translates to:
  /// **'Telefone ou e-mail'**
  String get phoneOrEmail;

  /// No description provided for @password.
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In pt, this message translates to:
  /// **'Esqueci minha senha'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get signIn;

  /// No description provided for @orDivider.
  ///
  /// In pt, this message translates to:
  /// **'ou'**
  String get orDivider;

  /// No description provided for @continueWithOtp.
  ///
  /// In pt, this message translates to:
  /// **'Continuar com código de acesso'**
  String get continueWithOtp;

  /// No description provided for @noAccountYet.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tem conta?'**
  String get noAccountYet;

  /// No description provided for @signUp.
  ///
  /// In pt, this message translates to:
  /// **'Cadastre-se'**
  String get signUp;

  /// No description provided for @securityNote.
  ///
  /// In pt, this message translates to:
  /// **'Conexão protegida e seus dados sob seu controle (LGPD).'**
  String get securityNote;

  /// No description provided for @otpTitle.
  ///
  /// In pt, this message translates to:
  /// **'Vamos confirmar seu acesso.'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Enviamos um código de verificação para o contato informado.'**
  String get otpSubtitle;

  /// No description provided for @otpDidNotReceive.
  ///
  /// In pt, this message translates to:
  /// **'Não recebeu o código?'**
  String get otpDidNotReceive;

  /// No description provided for @otpResend.
  ///
  /// In pt, this message translates to:
  /// **'Enviar novamente'**
  String get otpResend;

  /// No description provided for @otpConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar código'**
  String get otpConfirm;

  /// No description provided for @selectStoreTitle.
  ///
  /// In pt, this message translates to:
  /// **'Qual loja você costuma frequentar?'**
  String get selectStoreTitle;

  /// No description provided for @selectStoreSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Assim mostramos ofertas, preços e disponibilidade da loja escolhida.'**
  String get selectStoreSubtitle;

  /// No description provided for @selectStoreSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar supermercado ou endereço'**
  String get selectStoreSearchHint;

  /// No description provided for @useMyLocation.
  ///
  /// In pt, this message translates to:
  /// **'Usar minha localização'**
  String get useMyLocation;

  /// No description provided for @confirmMyStore.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar minha loja'**
  String get confirmMyStore;

  /// No description provided for @initialPrivacyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Você decide como quer aproveitar.'**
  String get initialPrivacyTitle;

  /// No description provided for @initialPrivacySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Personalize sua experiência de compras.'**
  String get initialPrivacySubtitle;

  /// No description provided for @consentPersonalizationTitle.
  ///
  /// In pt, this message translates to:
  /// **'Personalização de compras'**
  String get consentPersonalizationTitle;

  /// No description provided for @consentPersonalizationDesc.
  ///
  /// In pt, this message translates to:
  /// **'Permitir sugestões baseadas nos meus hábitos de compra.'**
  String get consentPersonalizationDesc;

  /// No description provided for @consentPromoTitle.
  ///
  /// In pt, this message translates to:
  /// **'Comunicação promocional'**
  String get consentPromoTitle;

  /// No description provided for @consentPromoDesc.
  ///
  /// In pt, this message translates to:
  /// **'Quero receber ofertas e novidades da minha loja.'**
  String get consentPromoDesc;

  /// No description provided for @privacySummary.
  ///
  /// In pt, this message translates to:
  /// **'Você pode alterar ou revogar qualquer permissão a qualquer momento na Central de Privacidade.'**
  String get privacySummary;

  /// No description provided for @readPrivacyPolicy.
  ///
  /// In pt, this message translates to:
  /// **'Conheça nossa política de privacidade'**
  String get readPrivacyPolicy;

  /// No description provided for @continueLabel.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get continueLabel;

  /// No description provided for @tabHome.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get tabHome;

  /// No description provided for @tabOffers.
  ///
  /// In pt, this message translates to:
  /// **'Ofertas'**
  String get tabOffers;

  /// No description provided for @tabLists.
  ///
  /// In pt, this message translates to:
  /// **'Listas'**
  String get tabLists;

  /// No description provided for @tabOrders.
  ///
  /// In pt, this message translates to:
  /// **'Pedidos'**
  String get tabOrders;

  /// No description provided for @tabAccount.
  ///
  /// In pt, this message translates to:
  /// **'Conta'**
  String get tabAccount;

  /// No description provided for @homeGreetingSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Vamos facilitar suas compras?'**
  String get homeGreetingSubtitle;

  /// No description provided for @myStore.
  ///
  /// In pt, this message translates to:
  /// **'Minha loja'**
  String get myStore;

  /// No description provided for @searchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar produtos, marcas e ofertas...'**
  String get searchHint;

  /// No description provided for @nextPurchaseTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sua próxima compra'**
  String get nextPurchaseTitle;

  /// No description provided for @nextPurchaseSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Alguns produtos podem estar na hora de repor.'**
  String get nextPurchaseSubtitle;

  /// No description provided for @basedOnHistory.
  ///
  /// In pt, this message translates to:
  /// **'Baseado no seu histórico de compras'**
  String get basedOnHistory;

  /// No description provided for @reviewAndAdd.
  ///
  /// In pt, this message translates to:
  /// **'Revisar e adicionar'**
  String get reviewAndAdd;

  /// No description provided for @offersForYou.
  ///
  /// In pt, this message translates to:
  /// **'Ofertas para você'**
  String get offersForYou;

  /// No description provided for @seeAll.
  ///
  /// In pt, this message translates to:
  /// **'Ver todas'**
  String get seeAll;

  /// No description provided for @buyAgain.
  ///
  /// In pt, this message translates to:
  /// **'Compre de novo'**
  String get buyAgain;

  /// No description provided for @continueWhereYouLeft.
  ///
  /// In pt, this message translates to:
  /// **'Continue de onde parou'**
  String get continueWhereYouLeft;

  /// No description provided for @saveSmartTitle.
  ///
  /// In pt, this message translates to:
  /// **'Economize'**
  String get saveSmartTitle;

  /// No description provided for @categoriesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Explore nossos produtos'**
  String get categoriesTitle;

  /// No description provided for @addToBag.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar à sacola'**
  String get addToBag;

  /// No description provided for @addLabel.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar'**
  String get addLabel;

  /// No description provided for @myBag.
  ///
  /// In pt, this message translates to:
  /// **'Minha sacola'**
  String get myBag;

  /// No description provided for @checkoutTitle.
  ///
  /// In pt, this message translates to:
  /// **'Finalizar compra'**
  String get checkoutTitle;

  /// No description provided for @confirmOrder.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar pedido'**
  String get confirmOrder;

  /// No description provided for @orderConfirmedTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pedido confirmado!'**
  String get orderConfirmedTitle;

  /// No description provided for @orderConfirmedSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Recebemos sua compra e já estamos preparando os próximos passos.'**
  String get orderConfirmedSubtitle;

  /// No description provided for @trackOrder.
  ///
  /// In pt, this message translates to:
  /// **'Acompanhar pedido'**
  String get trackOrder;

  /// No description provided for @backToHome.
  ///
  /// In pt, this message translates to:
  /// **'Voltar ao início'**
  String get backToHome;

  /// No description provided for @yourOrder.
  ///
  /// In pt, this message translates to:
  /// **'Seu pedido'**
  String get yourOrder;

  /// No description provided for @myOrders.
  ///
  /// In pt, this message translates to:
  /// **'Minhas compras'**
  String get myOrders;

  /// No description provided for @myLists.
  ///
  /// In pt, this message translates to:
  /// **'Minhas listas'**
  String get myLists;

  /// No description provided for @newList.
  ///
  /// In pt, this message translates to:
  /// **'+ Nova lista'**
  String get newList;

  /// No description provided for @convertListToCart.
  ///
  /// In pt, this message translates to:
  /// **'Transformar lista em carrinho'**
  String get convertListToCart;

  /// No description provided for @schedulePurchasesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Programe suas compras'**
  String get schedulePurchasesTitle;

  /// No description provided for @schedulePurchasesSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Organize sua rotina e receba um lembrete na hora certa.'**
  String get schedulePurchasesSubtitle;

  /// No description provided for @saveSchedule.
  ///
  /// In pt, this message translates to:
  /// **'Salvar programação'**
  String get saveSchedule;

  /// No description provided for @scheduleNoAutoChargeNotice.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma compra será realizada ou cobrada automaticamente. Você sempre revisa e confirma antes.'**
  String get scheduleNoAutoChargeNotice;

  /// No description provided for @myAccount.
  ///
  /// In pt, this message translates to:
  /// **'Minha conta'**
  String get myAccount;

  /// No description provided for @notificationsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Suas notificações'**
  String get notificationsTitle;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Você escolhe o que deseja receber.'**
  String get notificationsSubtitle;

  /// No description provided for @savePreferences.
  ///
  /// In pt, this message translates to:
  /// **'Salvar preferências'**
  String get savePreferences;

  /// No description provided for @privacySecurityTitle.
  ///
  /// In pt, this message translates to:
  /// **'Privacidade e segurança'**
  String get privacySecurityTitle;

  /// No description provided for @privacySecuritySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Seus dados, suas escolhas.'**
  String get privacySecuritySubtitle;

  /// No description provided for @signOut.
  ///
  /// In pt, this message translates to:
  /// **'Sair da conta'**
  String get signOut;

  /// No description provided for @tryAgain.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get tryAgain;

  /// No description provided for @errorGenericSection.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível exibir esta seção.'**
  String get errorGenericSection;

  /// No description provided for @aiAssistantTitle.
  ///
  /// In pt, this message translates to:
  /// **'Assistente SuperRap'**
  String get aiAssistantTitle;

  /// No description provided for @aiAssistantSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Sugestões com base real na sua loja e histórico'**
  String get aiAssistantSubtitle;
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
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
