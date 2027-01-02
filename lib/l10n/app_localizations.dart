import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_te.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('te'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Prila'**
  String get appName;

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String hello(String name);

  /// No description provided for @continueCta.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueCta;

  /// No description provided for @phoneLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get phoneLoginTitle;

  /// No description provided for @phoneLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a one-time password'**
  String get phoneLoginSubtitle;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get phoneHint;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code sent to'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {phone}'**
  String otpSubtitle(String phone);

  /// No description provided for @verifyOtp.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyOtp;

  /// Countdown shown under the OTP boxes; {time} is mm:ss, e.g. 00:30
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String otpResendIn(String time);

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @otpResent.
  ///
  /// In en, this message translates to:
  /// **'New code sent'**
  String get otpResent;

  /// No description provided for @otpChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get otpChangeNumber;

  /// No description provided for @otpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many OTP requests. Please wait and try again.'**
  String get otpRateLimited;

  /// No description provided for @otpSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the OTP. Please try again in a moment.'**
  String get otpSendFailed;

  /// No description provided for @otpCooldown.
  ///
  /// In en, this message translates to:
  /// **'Please wait a few seconds before requesting another OTP.'**
  String get otpCooldown;

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'This OTP has expired. Please request a new one.'**
  String get otpExpired;

  /// No description provided for @otpInvalid.
  ///
  /// In en, this message translates to:
  /// **'That OTP didn\'t work. Please check and try again.'**
  String get otpInvalid;

  /// No description provided for @permissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow location & notifications'**
  String get permissionsTitle;

  /// No description provided for @permissionsBody.
  ///
  /// In en, this message translates to:
  /// **'Prila needs your location to find nearby pilots and send trip updates.'**
  String get permissionsBody;

  /// No description provided for @allowPermissions.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get allowPermissions;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get skipForNow;

  /// No description provided for @maintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll be right back'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceBody.
  ///
  /// In en, this message translates to:
  /// **'Please try again shortly.'**
  String get maintenanceBody;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateOptionalTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateOptionalTitle;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open the store. Please update Prila from your app store.'**
  String get updateStoreUnavailable;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @myRides.
  ///
  /// In en, this message translates to:
  /// **'My Rides'**
  String get myRides;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOut;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGeneric;

  /// No description provided for @emptyGeneric.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get emptyGeneric;

  /// No description provided for @bikeRide.
  ///
  /// In en, this message translates to:
  /// **'Bike Ride'**
  String get bikeRide;

  /// No description provided for @autoRide.
  ///
  /// In en, this message translates to:
  /// **'Auto Ride'**
  String get autoRide;

  /// No description provided for @parcelLogistics.
  ///
  /// In en, this message translates to:
  /// **'Parcel / Logistics'**
  String get parcelLogistics;

  /// No description provided for @findRide.
  ///
  /// In en, this message translates to:
  /// **'Find Ride'**
  String get findRide;

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileSetupTitle;

  /// No description provided for @nameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get nameHint;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionLabel(String version);

  /// No description provided for @pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup;

  /// No description provided for @drop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get drop;

  /// No description provided for @pickupHint.
  ///
  /// In en, this message translates to:
  /// **'Pickup location'**
  String get pickupHint;

  /// No description provided for @dropHint.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get dropHint;

  /// No description provided for @couponCode.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get couponCode;

  /// No description provided for @prilaShakti.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi'**
  String get prilaShakti;

  /// No description provided for @prilaShaktiHint.
  ///
  /// In en, this message translates to:
  /// **'Match with female pilots only'**
  String get prilaShaktiHint;

  /// No description provided for @fareEstimate.
  ///
  /// In en, this message translates to:
  /// **'Fare estimate'**
  String get fareEstimate;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @cashOnly.
  ///
  /// In en, this message translates to:
  /// **'Pay cash to pilot'**
  String get cashOnly;

  /// No description provided for @getEstimate.
  ///
  /// In en, this message translates to:
  /// **'Get estimate'**
  String get getEstimate;

  /// No description provided for @refreshEstimate.
  ///
  /// In en, this message translates to:
  /// **'Refresh estimate'**
  String get refreshEstimate;

  /// No description provided for @yourRide.
  ///
  /// In en, this message translates to:
  /// **'Your ride'**
  String get yourRide;

  /// No description provided for @statusSearching.
  ///
  /// In en, this message translates to:
  /// **'Finding a pilot…'**
  String get statusSearching;

  /// No description provided for @statusPilotComing.
  ///
  /// In en, this message translates to:
  /// **'Pilot on the way'**
  String get statusPilotComing;

  /// No description provided for @statusPilotArrived.
  ///
  /// In en, this message translates to:
  /// **'Pilot arrived'**
  String get statusPilotArrived;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Trip in progress'**
  String get statusInProgress;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Trip completed'**
  String get statusCompleted;

  /// No description provided for @statusNoPilot.
  ///
  /// In en, this message translates to:
  /// **'No pilots nearby'**
  String get statusNoPilot;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @cancelledByYou.
  ///
  /// In en, this message translates to:
  /// **'You cancelled this ride'**
  String get cancelledByYou;

  /// No description provided for @cancelledByPilot.
  ///
  /// In en, this message translates to:
  /// **'Your pilot cancelled this ride'**
  String get cancelledByPilot;

  /// No description provided for @cancelledByPrila.
  ///
  /// In en, this message translates to:
  /// **'Prila cancelled this ride'**
  String get cancelledByPrila;

  /// No description provided for @cancelledReasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String cancelledReasonLine(String reason);

  /// No description provided for @cancelledFeeCharged.
  ///
  /// In en, this message translates to:
  /// **'Cancellation fee: {amount}'**
  String cancelledFeeCharged(String amount);

  /// No description provided for @cancelledNoFee.
  ///
  /// In en, this message translates to:
  /// **'No cancellation fee was charged'**
  String get cancelledNoFee;

  /// No description provided for @findingYourPilot.
  ///
  /// In en, this message translates to:
  /// **'Finding your pilot'**
  String get findingYourPilot;

  /// No description provided for @searchStatusContacting.
  ///
  /// In en, this message translates to:
  /// **'Contacting nearby pilots…'**
  String get searchStatusContacting;

  /// No description provided for @searchStatusClosest.
  ///
  /// In en, this message translates to:
  /// **'Checking who\'s closest to you…'**
  String get searchStatusClosest;

  /// No description provided for @searchStatusAlmost.
  ///
  /// In en, this message translates to:
  /// **'Almost there…'**
  String get searchStatusAlmost;

  /// No description provided for @estimatedFare.
  ///
  /// In en, this message translates to:
  /// **'Estimated fare'**
  String get estimatedFare;

  /// No description provided for @searchingPilots.
  ///
  /// In en, this message translates to:
  /// **'Looking for nearby pilots'**
  String get searchingPilots;

  /// No description provided for @shareOtp.
  ///
  /// In en, this message translates to:
  /// **'Share this OTP with your pilot to start'**
  String get shareOtp;

  /// No description provided for @fare.
  ///
  /// In en, this message translates to:
  /// **'Fare'**
  String get fare;

  /// No description provided for @rateRide.
  ///
  /// In en, this message translates to:
  /// **'Rate ride'**
  String get rateRide;

  /// No description provided for @cancelRide.
  ///
  /// In en, this message translates to:
  /// **'Cancel ride'**
  String get cancelRide;

  /// No description provided for @backHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backHome;

  /// No description provided for @howWasRide.
  ///
  /// In en, this message translates to:
  /// **'How was your ride?'**
  String get howWasRide;

  /// No description provided for @submitRating.
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get submitRating;

  /// No description provided for @ratingThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating!'**
  String get ratingThanks;

  /// No description provided for @noRidesYet.
  ///
  /// In en, this message translates to:
  /// **'No rides yet — book your first trip'**
  String get noRidesYet;

  /// No description provided for @activeRideBanner.
  ///
  /// In en, this message translates to:
  /// **'Active ride'**
  String get activeRideBanner;

  /// No description provided for @couponsOn.
  ///
  /// In en, this message translates to:
  /// **'Coupons available'**
  String get couponsOn;

  /// No description provided for @studentCoupon.
  ///
  /// In en, this message translates to:
  /// **'Student offer'**
  String get studentCoupon;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @shareTrip.
  ///
  /// In en, this message translates to:
  /// **'Share trip'**
  String get shareTrip;

  /// No description provided for @shareTripCopied.
  ///
  /// In en, this message translates to:
  /// **'Share link ready'**
  String get shareTripCopied;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// Title when pickup/drop is outside the service area. The explanation text comes from the server.
  ///
  /// In en, this message translates to:
  /// **'We\'re not here yet'**
  String get notHereYetTitle;

  /// No description provided for @notHereYetAction.
  ///
  /// In en, this message translates to:
  /// **'Try another location'**
  String get notHereYetAction;

  /// No description provided for @whereTo.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get whereTo;

  /// No description provided for @searchPickupHint.
  ///
  /// In en, this message translates to:
  /// **'Pickup location'**
  String get searchPickupHint;

  /// No description provided for @searchDropHint.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get searchDropHint;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get useCurrentLocation;

  /// No description provided for @setOnMap.
  ///
  /// In en, this message translates to:
  /// **'Set location on map'**
  String get setOnMap;

  /// No description provided for @setOnMapShort.
  ///
  /// In en, this message translates to:
  /// **'Set on map'**
  String get setOnMapShort;

  /// No description provided for @savedHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get savedHome;

  /// No description provided for @savedWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get savedWork;

  /// No description provided for @saveAsHome.
  ///
  /// In en, this message translates to:
  /// **'Save as Home'**
  String get saveAsHome;

  /// No description provided for @saveAsWork.
  ///
  /// In en, this message translates to:
  /// **'Save as Work'**
  String get saveAsWork;

  /// No description provided for @savedPlaceDone.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedPlaceDone;

  /// No description provided for @addHome.
  ///
  /// In en, this message translates to:
  /// **'Add Home'**
  String get addHome;

  /// No description provided for @addWork.
  ///
  /// In en, this message translates to:
  /// **'Add Work'**
  String get addWork;

  /// No description provided for @recentPlaces.
  ///
  /// In en, this message translates to:
  /// **'Recent places'**
  String get recentPlaces;

  /// No description provided for @noPlacesFound.
  ///
  /// In en, this message translates to:
  /// **'No matching places found — try a shorter landmark or tap Set on map'**
  String get noPlacesFound;

  /// No description provided for @searchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Search isn\'t working right now. You can set the place on the map.'**
  String get searchUnavailable;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternet;

  /// No description provided for @locationOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s location is off'**
  String get locationOffTitle;

  /// No description provided for @turnOnLocation.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOnLocation;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allowLocation;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get openSettings;

  /// No description provided for @locationNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow location so we can pick you up from where you are.'**
  String get locationNeeded;

  /// No description provided for @swapPlaces.
  ///
  /// In en, this message translates to:
  /// **'Swap pickup and drop'**
  String get swapPlaces;

  /// No description provided for @poweredByGoogle.
  ///
  /// In en, this message translates to:
  /// **'Powered by Google'**
  String get poweredByGoogle;

  /// No description provided for @setPickupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your pickup point'**
  String get setPickupTitle;

  /// No description provided for @setDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your drop point'**
  String get setDropTitle;

  /// No description provided for @confirmPickup.
  ///
  /// In en, this message translates to:
  /// **'Confirm pickup'**
  String get confirmPickup;

  /// No description provided for @confirmDrop.
  ///
  /// In en, this message translates to:
  /// **'Confirm drop'**
  String get confirmDrop;

  /// No description provided for @pinnedLocation.
  ///
  /// In en, this message translates to:
  /// **'Pinned location'**
  String get pinnedLocation;

  /// No description provided for @findingAddress.
  ///
  /// In en, this message translates to:
  /// **'Finding address…'**
  String get findingAddress;

  /// No description provided for @addressUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get the address. Move the pin a little to try again.'**
  String get addressUnavailable;

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @bookService.
  ///
  /// In en, this message translates to:
  /// **'Book {service}'**
  String bookService(String service);

  /// No description provided for @tripSummary.
  ///
  /// In en, this message translates to:
  /// **'{km} km · {min} min'**
  String tripSummary(String km, String min);

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @recenter.
  ///
  /// In en, this message translates to:
  /// **'Show pilot'**
  String get recenter;

  /// No description provided for @pilotEtaMin.
  ///
  /// In en, this message translates to:
  /// **'Arriving in {min} min'**
  String pilotEtaMin(String min);

  /// No description provided for @mapLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The map couldn\'t load. Check your internet and try again.'**
  String get mapLoadFailed;

  /// No description provided for @pilotCancelledFinding.
  ///
  /// In en, this message translates to:
  /// **'Your pilot cancelled. Finding you another pilot…'**
  String get pilotCancelledFinding;

  /// No description provided for @yourPilot.
  ///
  /// In en, this message translates to:
  /// **'Your pilot'**
  String get yourPilot;

  /// No description provided for @whoPays.
  ///
  /// In en, this message translates to:
  /// **'Who pays?'**
  String get whoPays;

  /// No description provided for @payAtPickup.
  ///
  /// In en, this message translates to:
  /// **'Pay at pickup'**
  String get payAtPickup;

  /// No description provided for @payAtPickupHint.
  ///
  /// In en, this message translates to:
  /// **'Sender pays the pilot at pickup'**
  String get payAtPickupHint;

  /// No description provided for @payAtDrop.
  ///
  /// In en, this message translates to:
  /// **'Pay at drop'**
  String get payAtDrop;

  /// No description provided for @payAtDropHint.
  ///
  /// In en, this message translates to:
  /// **'Receiver pays the pilot at drop'**
  String get payAtDropHint;

  /// No description provided for @payAtPickupLine.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} to the pilot at pickup'**
  String payAtPickupLine(String amount);

  /// No description provided for @payAtDropLine.
  ///
  /// In en, this message translates to:
  /// **'Receiver pays {amount} to the pilot at drop'**
  String payAtDropLine(String amount);

  /// No description provided for @vehicleBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get vehicleBike;

  /// No description provided for @vehicleAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get vehicleAuto;

  /// No description provided for @vehicleParcel.
  ///
  /// In en, this message translates to:
  /// **'Parcel'**
  String get vehicleParcel;

  /// No description provided for @vehicleLogistics.
  ///
  /// In en, this message translates to:
  /// **'Logistics'**
  String get vehicleLogistics;

  /// No description provided for @fareNight.
  ///
  /// In en, this message translates to:
  /// **'Night fare'**
  String get fareNight;

  /// No description provided for @fareRushHour.
  ///
  /// In en, this message translates to:
  /// **'Rush hour'**
  String get fareRushHour;

  /// No description provided for @fareHighDemand.
  ///
  /// In en, this message translates to:
  /// **'High demand'**
  String get fareHighDemand;

  /// No description provided for @fareTraffic.
  ///
  /// In en, this message translates to:
  /// **'Heavy traffic'**
  String get fareTraffic;

  /// No description provided for @fareTimesNormal.
  ///
  /// In en, this message translates to:
  /// **'{x}× the normal fare'**
  String fareTimesNormal(String x);

  /// No description provided for @acctSecApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get acctSecApp;

  /// No description provided for @acctSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get acctSoon;

  /// No description provided for @acctSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get acctSoonTitle;

  /// No description provided for @acctSoonBody.
  ///
  /// In en, this message translates to:
  /// **'We\'re building this for you. It will appear here the moment it\'s ready.'**
  String get acctSoonBody;

  /// No description provided for @nowLabel.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get nowLabel;

  /// No description provided for @serviceSubtitleBike.
  ///
  /// In en, this message translates to:
  /// **'Beat traffic'**
  String get serviceSubtitleBike;

  /// No description provided for @serviceSubtitleAuto.
  ///
  /// In en, this message translates to:
  /// **'Quick commute'**
  String get serviceSubtitleAuto;

  /// No description provided for @serviceSubtitleParcel.
  ///
  /// In en, this message translates to:
  /// **'Send packages'**
  String get serviceSubtitleParcel;

  /// No description provided for @serviceSubtitleLogistics.
  ///
  /// In en, this message translates to:
  /// **'Mini trucks'**
  String get serviceSubtitleLogistics;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get filterCompleted;

  /// No description provided for @filterCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get filterCancelled;

  /// No description provided for @rebook.
  ///
  /// In en, this message translates to:
  /// **'Rebook'**
  String get rebook;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// No description provided for @pillPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get pillPaid;

  /// No description provided for @pillCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get pillCompleted;

  /// No description provided for @pillNoPilot.
  ///
  /// In en, this message translates to:
  /// **'No pilot'**
  String get pillNoPilot;

  /// No description provided for @savedPlaces.
  ///
  /// In en, this message translates to:
  /// **'Saved Places'**
  String get savedPlaces;

  /// No description provided for @noSavedPlaces.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet. Save Home or Work while searching.'**
  String get noSavedPlaces;

  /// No description provided for @sosHint.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts & live share'**
  String get sosHint;

  /// No description provided for @pickupFrom.
  ///
  /// In en, this message translates to:
  /// **'Pickup from'**
  String get pickupFrom;

  /// No description provided for @ridesTab.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get ridesTab;

  /// No description provided for @badgeFastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get badgeFastest;

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add Place'**
  String get addPlace;

  /// No description provided for @hintSearchHome.
  ///
  /// In en, this message translates to:
  /// **'Search Home...'**
  String get hintSearchHome;

  /// No description provided for @hintSearchWork.
  ///
  /// In en, this message translates to:
  /// **'Search Work...'**
  String get hintSearchWork;

  /// No description provided for @hintRailway.
  ///
  /// In en, this message translates to:
  /// **'Railway Station...'**
  String get hintRailway;

  /// No description provided for @hintBusStand.
  ///
  /// In en, this message translates to:
  /// **'Bus Stand...'**
  String get hintBusStand;

  /// No description provided for @prilaCredits.
  ///
  /// In en, this message translates to:
  /// **'Prila Credits'**
  String get prilaCredits;

  /// No description provided for @creditsHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-applies from referrals & cashback'**
  String get creditsHint;

  /// No description provided for @creditsHintNoBalance.
  ///
  /// In en, this message translates to:
  /// **'Rider referral rewards appear as ride coupons below'**
  String get creditsHintNoBalance;

  /// No description provided for @couponsActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active} other{{count} active}}'**
  String couponsActiveBadge(int count);

  /// No description provided for @couponReadyBanner.
  ///
  /// In en, this message translates to:
  /// **'{title} ready to use'**
  String couponReadyBanner(String title);

  /// No description provided for @paymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethods;

  /// No description provided for @upiScanPay.
  ///
  /// In en, this message translates to:
  /// **'UPI Scan and Pay'**
  String get upiScanPay;

  /// No description provided for @upiScanPayHint.
  ///
  /// In en, this message translates to:
  /// **'Pay pilot via any UPI app'**
  String get upiScanPayHint;

  /// No description provided for @cashHint.
  ///
  /// In en, this message translates to:
  /// **'Pay directly after ride'**
  String get cashHint;

  /// No description provided for @creditsHistoryLink.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get creditsHistoryLink;

  /// No description provided for @walletDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get walletDefault;

  /// No description provided for @couponsSub.
  ///
  /// In en, this message translates to:
  /// **'Offers & discounts for your rides'**
  String get couponsSub;

  /// No description provided for @addCouponSub.
  ///
  /// In en, this message translates to:
  /// **'Enter a coupon for ride discounts'**
  String get addCouponSub;

  /// No description provided for @couponsReferrals.
  ///
  /// In en, this message translates to:
  /// **'Coupons & Referrals'**
  String get couponsReferrals;

  /// No description provided for @coupons.
  ///
  /// In en, this message translates to:
  /// **'Coupons'**
  String get coupons;

  /// No description provided for @addCouponCode.
  ///
  /// In en, this message translates to:
  /// **'Add coupon code'**
  String get addCouponCode;

  /// No description provided for @addReferralCode.
  ///
  /// In en, this message translates to:
  /// **'Add referral code'**
  String get addReferralCode;

  /// No description provided for @referralHint.
  ///
  /// In en, this message translates to:
  /// **'Got an invite code from a friend?'**
  String get referralHint;

  /// No description provided for @promoInputHint.
  ///
  /// In en, this message translates to:
  /// **'Enter code e.g. PRILA15'**
  String get promoInputHint;

  /// No description provided for @referralInputHint.
  ///
  /// In en, this message translates to:
  /// **'Enter invite code'**
  String get referralInputHint;

  /// No description provided for @applyCode.
  ///
  /// In en, this message translates to:
  /// **'Apply Code'**
  String get applyCode;

  /// No description provided for @noCouponsNow.
  ///
  /// In en, this message translates to:
  /// **'No coupons available right now'**
  String get noCouponsNow;

  /// No description provided for @promoSaved.
  ///
  /// In en, this message translates to:
  /// **'Code saved. It is applied when you book.'**
  String get promoSaved;

  /// No description provided for @promoNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Coupons are not available yet.'**
  String get promoNotAvailable;

  /// No description provided for @referralApplied.
  ///
  /// In en, this message translates to:
  /// **'Referral code added.'**
  String get referralApplied;

  /// No description provided for @referralNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Referral codes are not available yet.'**
  String get referralNotAvailable;

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t work. Check it and try again.'**
  String get codeInvalid;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @safetySos.
  ///
  /// In en, this message translates to:
  /// **'Safety & SOS'**
  String get safetySos;

  /// No description provided for @inviteFriendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite friends to Prila'**
  String get inviteFriendsTitle;

  /// No description provided for @shareCode.
  ///
  /// In en, this message translates to:
  /// **'Share code →'**
  String get shareCode;

  /// No description provided for @referEarnTitle.
  ///
  /// In en, this message translates to:
  /// **'Refer & Earn'**
  String get referEarnTitle;

  /// No description provided for @yourReferralCode.
  ///
  /// In en, this message translates to:
  /// **'Your referral code'**
  String get yourReferralCode;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @shareWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Share on WhatsApp'**
  String get shareWhatsApp;

  /// No description provided for @referralSoon.
  ///
  /// In en, this message translates to:
  /// **'Your invite code will appear here soon.'**
  String get referralSoon;

  /// No description provided for @couponsAutoSub.
  ///
  /// In en, this message translates to:
  /// **'We\'ll automatically apply the one that saves you the most'**
  String get couponsAutoSub;

  /// No description provided for @appAndMore.
  ///
  /// In en, this message translates to:
  /// **'App & More'**
  String get appAndMore;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get languageTitle;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @langTelugu.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get langTelugu;

  /// No description provided for @riderDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Rider'**
  String get riderDefaultName;

  /// No description provided for @creditHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No credit activity yet.'**
  String get creditHistoryEmpty;

  /// No description provided for @inviteShareText.
  ///
  /// In en, this message translates to:
  /// **'Join me on Prila! Use my code {code} when you sign up.'**
  String inviteShareText(String code);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get profilePhone;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGender;

  /// No description provided for @profileDob.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get profileDob;

  /// No description provided for @profileMemberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since'**
  String get profileMemberSince;

  /// No description provided for @profileEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get profileEmergency;

  /// No description provided for @addGender.
  ///
  /// In en, this message translates to:
  /// **'Add gender'**
  String get addGender;

  /// No description provided for @addEmail.
  ///
  /// In en, this message translates to:
  /// **'Add email'**
  String get addEmail;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get profileNameHint;

  /// No description provided for @nameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter your name (2–60 characters)'**
  String get nameInvalid;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get emailInvalid;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editName;

  /// No description provided for @editEmail.
  ///
  /// In en, this message translates to:
  /// **'Edit email'**
  String get editEmail;

  /// No description provided for @selectGender.
  ///
  /// In en, this message translates to:
  /// **'Select gender'**
  String get selectGender;

  /// No description provided for @selectDob.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get selectDob;

  /// No description provided for @emergencyContactName.
  ///
  /// In en, this message translates to:
  /// **'Contact name'**
  String get emergencyContactName;

  /// No description provided for @emergencyContactPhone.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get emergencyContactPhone;

  /// No description provided for @emergencyHint.
  ///
  /// In en, this message translates to:
  /// **'We will share your live trip with this person when you press SOS.'**
  String get emergencyHint;

  /// No description provided for @emergencyPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number'**
  String get emergencyPhoneInvalid;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get profileSaved;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @helpUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Support is not available right now'**
  String get helpUnavailable;

  /// No description provided for @tripDetails.
  ///
  /// In en, this message translates to:
  /// **'Trip details'**
  String get tripDetails;

  /// No description provided for @tripWith.
  ///
  /// In en, this message translates to:
  /// **'{service} with {driver}'**
  String tripWith(String service, String driver);

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @fareBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Fare breakdown'**
  String get fareBreakdown;

  /// No description provided for @baseFare.
  ///
  /// In en, this message translates to:
  /// **'Base fare'**
  String get baseFare;

  /// No description provided for @distanceFare.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distanceFare;

  /// No description provided for @timeFare.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeFare;

  /// No description provided for @waitingFare.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waitingFare;

  /// No description provided for @waitFreeCountdown.
  ///
  /// In en, this message translates to:
  /// **'Pilot is waiting · Free wait ends in {time} (₹{rate}/min after)'**
  String waitFreeCountdown(String time, String rate);

  /// No description provided for @waitChargeActive.
  ///
  /// In en, this message translates to:
  /// **'Waiting charge active · {time} (₹{rate}/min added to fare)'**
  String waitChargeActive(String time, String rate);

  /// No description provided for @promoDiscount.
  ///
  /// In en, this message translates to:
  /// **'Promo discount'**
  String get promoDiscount;

  /// No description provided for @platformFee.
  ///
  /// In en, this message translates to:
  /// **'Platform fee'**
  String get platformFee;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get totalPaid;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethodLabel;

  /// No description provided for @payUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payUpi;

  /// No description provided for @noRating.
  ///
  /// In en, this message translates to:
  /// **'No rating'**
  String get noRating;

  /// No description provided for @ratedStars.
  ///
  /// In en, this message translates to:
  /// **'Rated {n} ★'**
  String ratedStars(int n);

  /// No description provided for @getHelpRide.
  ///
  /// In en, this message translates to:
  /// **'Get help with this ride'**
  String get getHelpRide;

  /// No description provided for @getHelpRideSub.
  ///
  /// In en, this message translates to:
  /// **'Report an issue, lost item, or fare question'**
  String get getHelpRideSub;

  /// No description provided for @tripLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this trip'**
  String get tripLoadFailed;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map not available for this trip'**
  String get mapUnavailable;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Profile, saved places & logout'**
  String get settingsSubtitle;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'GENERAL'**
  String get settingsGeneral;

  /// No description provided for @settingsOthers.
  ///
  /// In en, this message translates to:
  /// **'OTHERS'**
  String get settingsOthers;

  /// No description provided for @favourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favourites;

  /// No description provided for @manageFavourites.
  ///
  /// In en, this message translates to:
  /// **'Manage favourite locations'**
  String get manageFavourites;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again with your phone number.'**
  String get logoutConfirmBody;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your account, ride history and saved places. This cannot be undone. Our support team will verify and complete the deletion.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountContinue.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get deleteAccountContinue;

  /// No description provided for @addressRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find an address for this spot. Move the pin a little and try again.'**
  String get addressRetry;

  /// No description provided for @phoneWhatsYourNumber.
  ///
  /// In en, this message translates to:
  /// **'What\'s your number?'**
  String get phoneWhatsYourNumber;

  /// No description provided for @phoneEnterHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 10-digit number'**
  String get phoneEnterHint;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @consentPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you confirm that you are 18 years of age and agree to the '**
  String get consentPrefix;

  /// No description provided for @consentAnd.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get consentAnd;

  /// No description provided for @termsLabel.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get termsLabel;

  /// No description provided for @privacyLabel.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyLabel;

  /// No description provided for @legalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This page is not available right now.'**
  String get legalUnavailable;

  /// No description provided for @tripMinDrop.
  ///
  /// In en, this message translates to:
  /// **'{min} min · Drop {time}'**
  String tripMinDrop(String min, String time);

  /// No description provided for @offers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offers;

  /// No description provided for @offersTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers & promo codes'**
  String get offersTitle;

  /// No description provided for @noOffers.
  ///
  /// In en, this message translates to:
  /// **'No offers right now'**
  String get noOffers;

  /// No description provided for @removeOffer.
  ///
  /// In en, this message translates to:
  /// **'Remove offer'**
  String get removeOffer;

  /// No description provided for @seatsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} seats'**
  String seatsCount(int n);

  /// No description provided for @payCashAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} in cash'**
  String payCashAmount(String amount);

  /// No description provided for @payUpiAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} by UPI'**
  String payUpiAmount(String amount);

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String paidAmount(String amount);

  /// No description provided for @promoCovered.
  ///
  /// In en, this message translates to:
  /// **'Prila covered {amount} with your promo'**
  String promoCovered(String amount);

  /// No description provided for @youPayLabel.
  ///
  /// In en, this message translates to:
  /// **'You pay'**
  String get youPayLabel;

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// No description provided for @searchAgain.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get searchAgain;

  /// No description provided for @noPilotsBody.
  ///
  /// In en, this message translates to:
  /// **'All nearby pilots are busy right now. Try again in a moment.'**
  String get noPilotsBody;

  /// No description provided for @ratingWhatWentWell.
  ///
  /// In en, this message translates to:
  /// **'What went well?'**
  String get ratingWhatWentWell;

  /// No description provided for @ratingWhatWentWrong.
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get ratingWhatWentWrong;

  /// No description provided for @ratingTagPolite.
  ///
  /// In en, this message translates to:
  /// **'Polite'**
  String get ratingTagPolite;

  /// No description provided for @ratingTagSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe driving'**
  String get ratingTagSafe;

  /// No description provided for @ratingTagOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get ratingTagOnTime;

  /// No description provided for @ratingTagClean.
  ///
  /// In en, this message translates to:
  /// **'Clean vehicle'**
  String get ratingTagClean;

  /// No description provided for @ratingTagKnewRoute.
  ///
  /// In en, this message translates to:
  /// **'Knew the route'**
  String get ratingTagKnewRoute;

  /// No description provided for @ratingTagRude.
  ///
  /// In en, this message translates to:
  /// **'Rude'**
  String get ratingTagRude;

  /// No description provided for @ratingTagUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Unsafe driving'**
  String get ratingTagUnsafe;

  /// No description provided for @ratingTagExtraMoney.
  ///
  /// In en, this message translates to:
  /// **'Asked extra money'**
  String get ratingTagExtraMoney;

  /// No description provided for @ratingTagLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get ratingTagLate;

  /// No description provided for @ratingTagDirty.
  ///
  /// In en, this message translates to:
  /// **'Dirty vehicle'**
  String get ratingTagDirty;

  /// No description provided for @ratingTagWrongRoute.
  ///
  /// In en, this message translates to:
  /// **'Wrong route'**
  String get ratingTagWrongRoute;

  /// No description provided for @boostTitle.
  ///
  /// In en, this message translates to:
  /// **'Raise your fare to find a pilot faster'**
  String get boostTitle;

  /// No description provided for @boostHint.
  ///
  /// In en, this message translates to:
  /// **'The extra goes straight to your pilot.'**
  String get boostHint;

  /// No description provided for @boostChip.
  ///
  /// In en, this message translates to:
  /// **'+{amount}'**
  String boostChip(String amount);

  /// No description provided for @fareBoost.
  ///
  /// In en, this message translates to:
  /// **'Fare boost'**
  String get fareBoost;

  /// No description provided for @earlierCancelFee.
  ///
  /// In en, this message translates to:
  /// **'Earlier cancellation fee'**
  String get earlierCancelFee;

  /// No description provided for @cancelDuesAdded.
  ///
  /// In en, this message translates to:
  /// **'+ {fee} cancellation fee from an earlier ride'**
  String cancelDuesAdded(String fee);

  /// No description provided for @cancelRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel ride request?'**
  String get cancelRequestTitle;

  /// No description provided for @cancelRequestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No cancellation fee will be charged.'**
  String get cancelRequestSubtitle;

  /// No description provided for @keepSearching.
  ///
  /// In en, this message translates to:
  /// **'Keep searching'**
  String get keepSearching;

  /// No description provided for @yesCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Yes, cancel request'**
  String get yesCancelRequest;

  /// No description provided for @cancelWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why do you want to cancel?'**
  String get cancelWhyTitle;

  /// No description provided for @cancelFreePill.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation'**
  String get cancelFreePill;

  /// No description provided for @cancelFeePill.
  ///
  /// In en, this message translates to:
  /// **'₹{fee} cancellation fee applies'**
  String cancelFeePill(String fee);

  /// No description provided for @cancelReasonLongWait.
  ///
  /// In en, this message translates to:
  /// **'Expected a shorter wait time'**
  String get cancelReasonLongWait;

  /// No description provided for @cancelReasonNotMoving.
  ///
  /// In en, this message translates to:
  /// **'Captain is not moving towards pickup'**
  String get cancelReasonNotMoving;

  /// No description provided for @cancelReasonAskedCancel.
  ///
  /// In en, this message translates to:
  /// **'Captain asked me to cancel'**
  String get cancelReasonAskedCancel;

  /// No description provided for @cancelReasonExtraMoney.
  ///
  /// In en, this message translates to:
  /// **'Captain asked for extra money / cash only'**
  String get cancelReasonExtraMoney;

  /// No description provided for @cancelReasonUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unable to contact Captain'**
  String get cancelReasonUnreachable;

  /// No description provided for @cancelReasonWrongLocation.
  ///
  /// In en, this message translates to:
  /// **'Entered wrong pickup or drop location'**
  String get cancelReasonWrongLocation;

  /// No description provided for @cancelReasonPlanChanged.
  ///
  /// In en, this message translates to:
  /// **'Plan changed / Ride no longer needed'**
  String get cancelReasonPlanChanged;

  /// No description provided for @cancelReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cancelReasonOther;

  /// No description provided for @cancelOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened (optional)'**
  String get cancelOtherHint;

  /// No description provided for @nudgeWrongLocation.
  ///
  /// In en, this message translates to:
  /// **'Wrong pickup or drop? You can fix it without cancelling.'**
  String get nudgeWrongLocation;

  /// No description provided for @editPickupDrop.
  ///
  /// In en, this message translates to:
  /// **'Edit pickup / drop'**
  String get editPickupDrop;

  /// No description provided for @nudgeUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Try calling your Captain once more before cancelling.'**
  String get nudgeUnreachable;

  /// No description provided for @callCaptain.
  ///
  /// In en, this message translates to:
  /// **'Call Captain'**
  String get callCaptain;

  /// No description provided for @chatWithCaptain.
  ///
  /// In en, this message translates to:
  /// **'Chat with Captain'**
  String get chatWithCaptain;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get chatMessageHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Tap a quick reply or type a message.'**
  String get chatEmpty;

  /// No description provided for @chatClosed.
  ///
  /// In en, this message translates to:
  /// **'Chat is closed for this ride.'**
  String get chatClosed;

  /// No description provided for @chatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Chat is not available right now.'**
  String get chatUnavailable;

  /// No description provided for @chatQuickRepliesLabel.
  ///
  /// In en, this message translates to:
  /// **'Quick replies'**
  String get chatQuickRepliesLabel;

  /// No description provided for @chatQuickWhereAreYou.
  ///
  /// In en, this message translates to:
  /// **'Where are you?'**
  String get chatQuickWhereAreYou;

  /// No description provided for @chatQuickAtPickup.
  ///
  /// In en, this message translates to:
  /// **'I\'m at the pickup point'**
  String get chatQuickAtPickup;

  /// No description provided for @chatQuickComingNow.
  ///
  /// In en, this message translates to:
  /// **'Coming now'**
  String get chatQuickComingNow;

  /// No description provided for @chatQuickWait2.
  ///
  /// In en, this message translates to:
  /// **'Please wait 2 mins'**
  String get chatQuickWait2;

  /// No description provided for @chatQuickCallMe.
  ///
  /// In en, this message translates to:
  /// **'Call me'**
  String get chatQuickCallMe;

  /// No description provided for @nudgeFindAnother.
  ///
  /// In en, this message translates to:
  /// **'We\'ll release this Captain and find you a new one right away.'**
  String get nudgeFindAnother;

  /// No description provided for @keepMyRide.
  ///
  /// In en, this message translates to:
  /// **'Keep my ride'**
  String get keepMyRide;

  /// No description provided for @findAnotherCaptain.
  ///
  /// In en, this message translates to:
  /// **'Find another Captain'**
  String get findAnotherCaptain;

  /// No description provided for @yesCancelRide.
  ///
  /// In en, this message translates to:
  /// **'Yes, cancel ride'**
  String get yesCancelRide;

  /// No description provided for @rideCancelledSnack.
  ///
  /// In en, this message translates to:
  /// **'Ride cancelled'**
  String get rideCancelledSnack;

  /// No description provided for @locationPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on location'**
  String get locationPromptTitle;

  /// No description provided for @locationPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Prila needs your location to set your pickup point and show Captains near you.'**
  String get locationPromptBody;

  /// No description provided for @noThanks.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get noThanks;

  /// No description provided for @locationGpsOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Location is off · Tap to enable for accurate pickup'**
  String get locationGpsOffBanner;

  /// No description provided for @locationPermissionBanner.
  ///
  /// In en, this message translates to:
  /// **'Location permission off · Tap to allow'**
  String get locationPermissionBanner;

  /// No description provided for @locationOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Location is off • Tap to turn on'**
  String get locationOffBanner;

  /// No description provided for @findingLocation.
  ///
  /// In en, this message translates to:
  /// **'Finding your location...'**
  String get findingLocation;

  /// No description provided for @setPickupLocation.
  ///
  /// In en, this message translates to:
  /// **'Set pickup location'**
  String get setPickupLocation;

  /// No description provided for @comingSoonBadge.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoonBadge;

  /// No description provided for @comingSoonDefaultMessage.
  ///
  /// In en, this message translates to:
  /// **'Launching soon in your area!'**
  String get comingSoonDefaultMessage;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @servicesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Services are currently unavailable in your area. Check back shortly.'**
  String get servicesUnavailable;

  /// No description provided for @notifPreferences.
  ///
  /// In en, this message translates to:
  /// **'Notification preferences'**
  String get notifPreferences;

  /// No description provided for @notifRideUpdates.
  ///
  /// In en, this message translates to:
  /// **'Ride updates'**
  String get notifRideUpdates;

  /// No description provided for @notifAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get notifAlwaysOn;

  /// No description provided for @notifOffersPromos.
  ///
  /// In en, this message translates to:
  /// **'Offers & promos'**
  String get notifOffersPromos;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @filterRides.
  ///
  /// In en, this message translates to:
  /// **'Rides'**
  String get filterRides;

  /// No description provided for @filterOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get filterOffers;

  /// No description provided for @groupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get groupToday;

  /// No description provided for @groupEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get groupEarlier;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get justNow;

  /// No description provided for @profileChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Wrong number? Log out'**
  String get profileChangeNumber;

  /// No description provided for @profileSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A few details and you\'re ready to ride.'**
  String get profileSetupSubtitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @genderShaktiHelper.
  ///
  /// In en, this message translates to:
  /// **'Female riders unlock Shakthi — ride exclusively with female Captains.'**
  String get genderShaktiHelper;

  /// No description provided for @dobPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'DD / MM / YYYY'**
  String get dobPlaceholder;

  /// No description provided for @dobUnderage.
  ///
  /// In en, this message translates to:
  /// **'You must be {min} or older to use Prila'**
  String dobUnderage(String min);

  /// No description provided for @studentUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Student coupons unlocked!'**
  String get studentUnlocked;

  /// No description provided for @shakthiBikeName.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi Bike'**
  String get shakthiBikeName;

  /// No description provided for @shakthiAutoName.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi Auto'**
  String get shakthiAutoName;

  /// No description provided for @shakthiSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi'**
  String get shakthiSwitchTitle;

  /// No description provided for @shakthiSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Any nearby pilot · switch on for women pilots only'**
  String get shakthiSwitchOff;

  /// No description provided for @shakthiTagline.
  ///
  /// In en, this message translates to:
  /// **'Women pilots only · same fare'**
  String get shakthiTagline;

  /// No description provided for @shakthiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No Shakthi pilots online right now'**
  String get shakthiUnavailable;

  /// No description provided for @shakthiDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'Shakthi rides are strictly for women passengers; pilots may cancel without penalty if a male rider boards alone.'**
  String get shakthiDisclaimerBody;

  /// No description provided for @shakthiDisclaimerConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand, book Shakthi'**
  String get shakthiDisclaimerConfirm;

  /// No description provided for @shakthiDisclaimerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get shakthiDisclaimerCancel;

  /// No description provided for @cancelReasonPilotMismatch.
  ///
  /// In en, this message translates to:
  /// **'Pilot does not match photo / gender'**
  String get cancelReasonPilotMismatch;

  /// No description provided for @cancelReasonPilotMismatchNote.
  ///
  /// In en, this message translates to:
  /// **'₹0 fee · Instant safety review'**
  String get cancelReasonPilotMismatchNote;

  /// No description provided for @shaktiToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Shakthi • Female Captain Only'**
  String get shaktiToggleTitle;

  /// No description provided for @shaktiNoneNearby.
  ///
  /// In en, this message translates to:
  /// **'No Shakthi Captains online nearby right now.'**
  String get shaktiNoneNearby;

  /// No description provided for @noShaktiTitle.
  ///
  /// In en, this message translates to:
  /// **'No Shakthi Captains available right now'**
  String get noShaktiTitle;

  /// No description provided for @tryShaktiAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Shakthi Again'**
  String get tryShaktiAgain;

  /// No description provided for @bookAnyCaptain.
  ///
  /// In en, this message translates to:
  /// **'Book any verified Captain'**
  String get bookAnyCaptain;

  /// No description provided for @shaktiCaptainBadge.
  ///
  /// In en, this message translates to:
  /// **'Shakthi Captain'**
  String get shaktiCaptainBadge;

  /// No description provided for @studentPerksTitle.
  ///
  /// In en, this message translates to:
  /// **'Student Perks'**
  String get studentPerksTitle;

  /// No description provided for @studentNoneSub.
  ///
  /// In en, this message translates to:
  /// **'Verify your College ID for exclusive offers'**
  String get studentNoneSub;

  /// No description provided for @studentPendingPill.
  ///
  /// In en, this message translates to:
  /// **'Under Review'**
  String get studentPendingPill;

  /// No description provided for @studentPendingSub.
  ///
  /// In en, this message translates to:
  /// **'Under Review • Usually verified within 24 hrs'**
  String get studentPendingSub;

  /// No description provided for @studentVerifiedBadge.
  ///
  /// In en, this message translates to:
  /// **'Verified Student'**
  String get studentVerifiedBadge;

  /// No description provided for @studentValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String studentValidUntil(String date);

  /// No description provided for @studentFailedPill.
  ///
  /// In en, this message translates to:
  /// **'Verification Failed'**
  String get studentFailedPill;

  /// No description provided for @studentExpiredPill.
  ///
  /// In en, this message translates to:
  /// **'ID Expired'**
  String get studentExpiredPill;

  /// No description provided for @studentExpiredSub.
  ///
  /// In en, this message translates to:
  /// **'Your Student ID has expired. Upload a current ID to keep student coupons.'**
  String get studentExpiredSub;

  /// No description provided for @studentReupload.
  ///
  /// In en, this message translates to:
  /// **'Re-upload ID'**
  String get studentReupload;

  /// No description provided for @studentScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Student ID'**
  String get studentScreenTitle;

  /// No description provided for @studentGuidelinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Guidelines for Fast Approval'**
  String get studentGuidelinesTitle;

  /// No description provided for @studentRule1.
  ///
  /// In en, this message translates to:
  /// **'Upload both Front & Back of your valid College / University ID card.'**
  String get studentRule1;

  /// No description provided for @studentRule2.
  ///
  /// In en, this message translates to:
  /// **'Clear, well-lit photo: place it flat on a table, no blur, glare, or cut-off corners.'**
  String get studentRule2;

  /// No description provided for @studentRule3.
  ///
  /// In en, this message translates to:
  /// **'Details must be readable: your photo, name, college name, and validity/batch year.'**
  String get studentRule3;

  /// No description provided for @studentRule4.
  ///
  /// In en, this message translates to:
  /// **'Name match required: the name on your ID must match your Prila profile name ({name}).'**
  String studentRule4(String name);

  /// No description provided for @studentCollegeLabel.
  ///
  /// In en, this message translates to:
  /// **'College / Institute name'**
  String get studentCollegeLabel;

  /// No description provided for @studentCollegeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Kakatiya Government College'**
  String get studentCollegeHint;

  /// No description provided for @studentFrontTitle.
  ///
  /// In en, this message translates to:
  /// **'Front of ID Card'**
  String get studentFrontTitle;

  /// No description provided for @studentFrontCaption.
  ///
  /// In en, this message translates to:
  /// **'Photo, Name & College Name'**
  String get studentFrontCaption;

  /// No description provided for @studentBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Back of ID Card'**
  String get studentBackTitle;

  /// No description provided for @studentBackCaption.
  ///
  /// In en, this message translates to:
  /// **'Validity Year, Roll No. & Address/Stamp'**
  String get studentBackCaption;

  /// No description provided for @studentTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo (Camera)'**
  String get studentTakePhoto;

  /// No description provided for @studentChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get studentChooseGallery;

  /// No description provided for @studentRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get studentRetake;

  /// No description provided for @studentPreviewFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Preview Fullscreen'**
  String get studentPreviewFullscreen;

  /// No description provided for @studentSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit for Verification'**
  String get studentSubmit;

  /// No description provided for @studentUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get studentUploading;

  /// No description provided for @studentSubmittedTitle.
  ///
  /// In en, this message translates to:
  /// **'Under Review'**
  String get studentSubmittedTitle;

  /// No description provided for @studentSubmittedBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ve got your ID. It\'s usually verified within 24 hours and we\'ll notify you.'**
  String get studentSubmittedBody;

  /// No description provided for @studentDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get studentDone;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting;

  /// No description provided for @studentBadge.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get studentBadge;

  /// No description provided for @dobLockedRow.
  ///
  /// In en, this message translates to:
  /// **'Locked. Contact Support to change.'**
  String get dobLockedRow;

  /// No description provided for @slideToBook.
  ///
  /// In en, this message translates to:
  /// **'Slide to book {service}'**
  String slideToBook(String service);

  /// No description provided for @tapToFlip.
  ///
  /// In en, this message translates to:
  /// **'Tap to flip'**
  String get tapToFlip;

  /// No description provided for @welcomeAboard.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set'**
  String get welcomeAboard;

  /// No description provided for @studentPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'College student? Unlock exclusive ride offers'**
  String get studentPromptTitle;

  /// No description provided for @studentPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Verify your College ID once and get student ride offers.'**
  String get studentPromptBody;

  /// No description provided for @uploadCollegeId.
  ///
  /// In en, this message translates to:
  /// **'Upload College ID'**
  String get uploadCollegeId;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @ridePinLabel.
  ///
  /// In en, this message translates to:
  /// **'Ride PIN'**
  String get ridePinLabel;

  /// No description provided for @ridePinCaption.
  ///
  /// In en, this message translates to:
  /// **'Your personal ride PIN'**
  String get ridePinCaption;

  /// No description provided for @ridePinRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh PIN'**
  String get ridePinRefresh;

  /// No description provided for @ridePinRefreshTitle.
  ///
  /// In en, this message translates to:
  /// **'Refresh your Ride PIN?'**
  String get ridePinRefreshTitle;

  /// No description provided for @ridePinRefreshBody.
  ///
  /// In en, this message translates to:
  /// **'Your old PIN stops working right away. Tell your new PIN to your pilot.'**
  String get ridePinRefreshBody;

  /// No description provided for @ridePinUpdated.
  ///
  /// In en, this message translates to:
  /// **'Ride PIN updated'**
  String get ridePinUpdated;

  /// No description provided for @ridePinRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your Ride PIN. Please try again.'**
  String get ridePinRefreshFailed;

  /// No description provided for @rideOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Ride OTP'**
  String get rideOtpLabel;

  /// No description provided for @perkFreeRidePill.
  ///
  /// In en, this message translates to:
  /// **'1 FREE RIDE · up to ₹40'**
  String get perkFreeRidePill;

  /// No description provided for @perkRoutePickup.
  ///
  /// In en, this message translates to:
  /// **'College Gate'**
  String get perkRoutePickup;

  /// No description provided for @perkRouteDrop.
  ///
  /// In en, this message translates to:
  /// **'Town Center'**
  String get perkRouteDrop;

  /// No description provided for @perkRegularFare.
  ///
  /// In en, this message translates to:
  /// **'₹35'**
  String get perkRegularFare;

  /// No description provided for @perkStudentFare.
  ///
  /// In en, this message translates to:
  /// **'Student ₹25'**
  String get perkStudentFare;

  /// No description provided for @perkVerifiedPill.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get perkVerifiedPill;

  /// No description provided for @perkSkipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get perkSkipForNow;

  /// No description provided for @couponApplyRow.
  ///
  /// In en, this message translates to:
  /// **'Apply coupon'**
  String get couponApplyRow;

  /// No description provided for @couponSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply coupon'**
  String get couponSheetTitle;

  /// No description provided for @couponEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter coupon code'**
  String get couponEnterCode;

  /// No description provided for @couponOffersAvailable.
  ///
  /// In en, this message translates to:
  /// **'{n} offers available'**
  String couponOffersAvailable(String n);

  /// No description provided for @couponBestOffer.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} with {code}'**
  String couponBestOffer(String amount, String code);

  /// No description provided for @couponSave.
  ///
  /// In en, this message translates to:
  /// **'Save {amount}'**
  String couponSave(String amount);

  /// No description provided for @couponPill.
  ///
  /// In en, this message translates to:
  /// **'{code} · -{amount}'**
  String couponPill(String code, String amount);

  /// No description provided for @couponRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove coupon'**
  String get couponRemove;

  /// No description provided for @couponNoOffers.
  ///
  /// In en, this message translates to:
  /// **'No coupons available for this trip right now'**
  String get couponNoOffers;

  /// No description provided for @couponClearedNote.
  ///
  /// In en, this message translates to:
  /// **'{code} was removed: {reason}'**
  String couponClearedNote(String code, String reason);

  /// No description provided for @couponStackingHint.
  ///
  /// In en, this message translates to:
  /// **'A discount is already applied to this fare'**
  String get couponStackingHint;

  /// No description provided for @couponMinFareTag.
  ///
  /// In en, this message translates to:
  /// **'Min fare {amount}'**
  String couponMinFareTag(String amount);

  /// No description provided for @couponShakthiTag.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi only'**
  String get couponShakthiTag;

  /// No description provided for @couponErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'Coupons are not available right now.'**
  String get couponErrDisabled;

  /// No description provided for @couponErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'This coupon code is not valid.'**
  String get couponErrInvalid;

  /// No description provided for @couponErrNotStarted.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not active yet.'**
  String get couponErrNotStarted;

  /// No description provided for @couponErrExpired.
  ///
  /// In en, this message translates to:
  /// **'This coupon has expired.'**
  String get couponErrExpired;

  /// No description provided for @couponErrExhausted.
  ///
  /// In en, this message translates to:
  /// **'This coupon has been fully claimed.'**
  String get couponErrExhausted;

  /// No description provided for @couponErrNotToday.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not valid today.'**
  String get couponErrNotToday;

  /// No description provided for @couponErrNotApplicable.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not valid for this trip.'**
  String get couponErrNotApplicable;

  /// No description provided for @couponErrMinFare.
  ///
  /// In en, this message translates to:
  /// **'This fare is below the minimum for this coupon.'**
  String get couponErrMinFare;

  /// No description provided for @couponErrShakthiOnly.
  ///
  /// In en, this message translates to:
  /// **'This coupon is for Prila Shakthi rides. Choose Prila Shakthi to use it.'**
  String get couponErrShakthiOnly;

  /// No description provided for @couponErrStudentsOnly.
  ///
  /// In en, this message translates to:
  /// **'This coupon is for verified students only.'**
  String get couponErrStudentsOnly;

  /// No description provided for @couponErrAudience.
  ///
  /// In en, this message translates to:
  /// **'This coupon isn\'t available for your account.'**
  String get couponErrAudience;

  /// No description provided for @couponErrUserLimit.
  ///
  /// In en, this message translates to:
  /// **'You have already used this coupon.'**
  String get couponErrUserLimit;

  /// No description provided for @couponErrDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s limit for this coupon. Try again tomorrow.'**
  String get couponErrDailyLimit;

  /// No description provided for @couponErrStacking.
  ///
  /// In en, this message translates to:
  /// **'A discount is already applied to this fare, so a coupon can\'t be added.'**
  String get couponErrStacking;

  /// No description provided for @couponErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'That coupon didn\'t work. Try another one.'**
  String get couponErrGeneric;

  /// No description provided for @paymentMethodUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That payment method isn\'t available right now. Please pick cash.'**
  String get paymentMethodUnavailable;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @bookNow.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get bookNow;

  /// No description provided for @couponDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get couponDetails;

  /// No description provided for @bookWithCoupon.
  ///
  /// In en, this message translates to:
  /// **'Book with this coupon'**
  String get bookWithCoupon;

  /// No description provided for @couponsMultipleTitle.
  ///
  /// In en, this message translates to:
  /// **'You have multiple coupons'**
  String get couponsMultipleTitle;

  /// No description provided for @couponWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'You have a coupon waiting'**
  String get couponWaitingTitle;

  /// No description provided for @couponHeadline.
  ///
  /// In en, this message translates to:
  /// **'{discount} off {scope}'**
  String couponHeadline(String discount, String scope);

  /// No description provided for @couponHeadlineAny.
  ///
  /// In en, this message translates to:
  /// **'{discount} off your rides'**
  String couponHeadlineAny(String discount);

  /// No description provided for @couponScopeService.
  ///
  /// In en, this message translates to:
  /// **'{service} rides'**
  String couponScopeService(String service);

  /// No description provided for @couponScopeShakthi.
  ///
  /// In en, this message translates to:
  /// **'Prila Shakthi rides'**
  String get couponScopeShakthi;

  /// No description provided for @couponPercentOff.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String couponPercentOff(String value);

  /// No description provided for @couponMetaLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} left'**
  String couponMetaLeft(String n);

  /// No description provided for @couponMetaLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{n} left today'**
  String couponMetaLeftToday(String n);

  /// No description provided for @couponMetaUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount} off'**
  String couponMetaUpTo(String amount);

  /// No description provided for @couponUseBy.
  ///
  /// In en, this message translates to:
  /// **'Use by {date}'**
  String couponUseBy(String date);

  /// No description provided for @couponEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every {days} (IST)'**
  String couponEveryDay(String days);

  /// No description provided for @couponWeekday.
  ///
  /// In en, this message translates to:
  /// **'{day, select, d0{Sunday} d1{Monday} d2{Tuesday} d3{Wednesday} d4{Thursday} d5{Friday} d6{Saturday} other{}}'**
  String couponWeekday(String day);

  /// No description provided for @couponStudentsOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified students only'**
  String get couponStudentsOnly;

  /// No description provided for @couponNewUsersOnly.
  ///
  /// In en, this message translates to:
  /// **'New riders only'**
  String get couponNewUsersOnly;

  /// No description provided for @couponTermMinFare.
  ///
  /// In en, this message translates to:
  /// **'Minimum fare'**
  String get couponTermMinFare;

  /// No description provided for @couponTermMaxDiscount.
  ///
  /// In en, this message translates to:
  /// **'Maximum discount'**
  String get couponTermMaxDiscount;

  /// No description provided for @couponTermServices.
  ///
  /// In en, this message translates to:
  /// **'Valid on'**
  String get couponTermServices;

  /// No description provided for @couponTermCities.
  ///
  /// In en, this message translates to:
  /// **'Valid in'**
  String get couponTermCities;

  /// No description provided for @couponTermPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get couponTermPayment;

  /// No description provided for @couponTermUses.
  ///
  /// In en, this message translates to:
  /// **'Your uses left'**
  String get couponTermUses;

  /// No description provided for @couponTermValidity.
  ///
  /// In en, this message translates to:
  /// **'Validity'**
  String get couponTermValidity;

  /// No description provided for @couponTermFor.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get couponTermFor;

  /// No description provided for @couponAllServices.
  ///
  /// In en, this message translates to:
  /// **'All services'**
  String get couponAllServices;

  /// No description provided for @couponAllCities.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get couponAllCities;

  /// No description provided for @couponAnyPayment.
  ///
  /// In en, this message translates to:
  /// **'Cash or UPI'**
  String get couponAnyPayment;

  /// No description provided for @couponNoMinFare.
  ///
  /// In en, this message translates to:
  /// **'No minimum'**
  String get couponNoMinFare;

  /// No description provided for @couponNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get couponNoLimit;

  /// No description provided for @couponNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get couponNoEnd;

  /// No description provided for @couponAllRiders.
  ///
  /// In en, this message translates to:
  /// **'All riders'**
  String get couponAllRiders;

  /// No description provided for @couponTapToCopy.
  ///
  /// In en, this message translates to:
  /// **'Tap to copy'**
  String get couponTapToCopy;

  /// No description provided for @couponAutoPill.
  ///
  /// In en, this message translates to:
  /// **'{code} · Auto-applied (-{amount})'**
  String couponAutoPill(String code, String amount);

  /// No description provided for @couponChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get couponChange;

  /// No description provided for @couponTicketGet.
  ///
  /// In en, this message translates to:
  /// **'Get {offer}'**
  String couponTicketGet(String offer);

  /// No description provided for @couponTicketDetails.
  ///
  /// In en, this message translates to:
  /// **'Coupon details'**
  String get couponTicketDetails;

  /// No description provided for @couponsAutoNote.
  ///
  /// In en, this message translates to:
  /// **'Best eligible coupon auto-applies when you book'**
  String get couponsAutoNote;

  /// No description provided for @couponsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available coupons ({count})'**
  String couponsAvailable(int count);

  /// No description provided for @couponValidTill.
  ///
  /// In en, this message translates to:
  /// **'Valid till {date}'**
  String couponValidTill(String date);

  /// No description provided for @couponsTermsNote.
  ///
  /// In en, this message translates to:
  /// **'All terms & conditions apply'**
  String get couponsTermsNote;

  /// No description provided for @couponOff.
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String couponOff(String amount);

  /// No description provided for @couponAppliedAuto.
  ///
  /// In en, this message translates to:
  /// **'{code} · Auto-applied · Saving {amount}'**
  String couponAppliedAuto(String code, String amount);

  /// No description provided for @couponAppliedManual.
  ///
  /// In en, this message translates to:
  /// **'{code} · Saving {amount}'**
  String couponAppliedManual(String code, String amount);

  /// No description provided for @couponRemoveShort.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get couponRemoveShort;

  /// No description provided for @haveReferralCode.
  ///
  /// In en, this message translates to:
  /// **'Have a referral code?'**
  String get haveReferralCode;

  /// No description provided for @referralFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter friend\'s referral code'**
  String get referralFieldHint;

  /// No description provided for @referralFieldClear.
  ///
  /// In en, this message translates to:
  /// **'Clear referral code'**
  String get referralFieldClear;

  /// No description provided for @referralErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'That referral code isn\'t valid. Check it and try again.'**
  String get referralErrInvalid;

  /// No description provided for @referralErrSelf.
  ///
  /// In en, this message translates to:
  /// **'You can\'t use your own referral code.'**
  String get referralErrSelf;

  /// No description provided for @referralErrAlreadyOnboarded.
  ///
  /// In en, this message translates to:
  /// **'Referral codes can only be added by new riders.'**
  String get referralErrAlreadyOnboarded;

  /// No description provided for @referralErrAlreadyReferred.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already used a referral code.'**
  String get referralErrAlreadyReferred;

  /// No description provided for @referralErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'Referrals are paused right now. Check back soon!'**
  String get referralErrDisabled;

  /// No description provided for @referralProgramBreak.
  ///
  /// In en, this message translates to:
  /// **'Referral program is currently on break. Check back soon!'**
  String get referralProgramBreak;

  /// No description provided for @referredWithCode.
  ///
  /// In en, this message translates to:
  /// **'Referred with code {code}'**
  String referredWithCode(String code);

  /// No description provided for @referralErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add this referral code. Try again.'**
  String get referralErrGeneric;

  /// No description provided for @referEarnSub.
  ///
  /// In en, this message translates to:
  /// **'Invite friends, you both get a ₹{amount} ride coupon'**
  String referEarnSub(String amount);

  /// No description provided for @referEarnSubGeneric.
  ///
  /// In en, this message translates to:
  /// **'Invite friends, you both get a ride coupon'**
  String get referEarnSubGeneric;

  /// No description provided for @referralExplain.
  ///
  /// In en, this message translates to:
  /// **'Invite friends to Prila. When they complete {requiredTrips, plural, =1{1 ride} other{{requiredTrips} rides}}, you both get a ₹{amount} ride coupon.'**
  String referralExplain(int requiredTrips, String amount);

  /// No description provided for @referralLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your referral details.'**
  String get referralLoadError;

  /// No description provided for @referralRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get referralRetry;

  /// No description provided for @referralCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get referralCopyCode;

  /// No description provided for @referralShare.
  ///
  /// In en, this message translates to:
  /// **'Share via WhatsApp'**
  String get referralShare;

  /// No description provided for @referralShareCopied.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open WhatsApp. The message was copied instead.'**
  String get referralShareCopied;

  /// No description provided for @referralInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get referralInvited;

  /// No description provided for @referralRewardsEarned.
  ///
  /// In en, this message translates to:
  /// **'Rewards Earned'**
  String get referralRewardsEarned;

  /// No description provided for @referralFriendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your invites'**
  String get referralFriendsTitle;

  /// No description provided for @referralNoInvites.
  ///
  /// In en, this message translates to:
  /// **'No invites yet. Share your code to get started.'**
  String get referralNoInvites;

  /// No description provided for @referralFriendDefault.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get referralFriendDefault;

  /// No description provided for @referralProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} rides'**
  String referralProgress(int done, int total);

  /// No description provided for @referralStatusPending.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get referralStatusPending;

  /// No description provided for @referralStatusQualified.
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get referralStatusQualified;

  /// No description provided for @referralStatusCredited.
  ///
  /// In en, this message translates to:
  /// **'Reward received'**
  String get referralStatusCredited;

  /// No description provided for @referralStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Not eligible'**
  String get referralStatusRejected;

  /// No description provided for @adSponsored.
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get adSponsored;

  /// No description provided for @adDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss ad'**
  String get adDismiss;

  /// No description provided for @settingsHelpButton.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsHelpButton;

  /// No description provided for @settingsDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get settingsDeleteAccountTitle;

  /// No description provided for @settingsDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your account will be closed immediately and your saved places removed. You can\'t undo this yourself: to get the account back you must email our support team, and a restore can be done only once.'**
  String get settingsDeleteAccountBody;

  /// No description provided for @settingsDeleteAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get settingsDeleteAccountAction;

  /// No description provided for @deleteAccountActiveRide.
  ///
  /// In en, this message translates to:
  /// **'You have a ride in progress. Finish or cancel it before deleting your account.'**
  String get deleteAccountActiveRide;

  /// No description provided for @logoutBlockedActiveRide.
  ///
  /// In en, this message translates to:
  /// **'You have a ride in progress. Finish or cancel it before logging out.'**
  String get logoutBlockedActiveRide;

  /// No description provided for @logoutCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check if you have a live ride. Check your internet connection and try again.'**
  String get logoutCheckFailed;

  /// No description provided for @gateBackToRide.
  ///
  /// In en, this message translates to:
  /// **'Back to your ride'**
  String get gateBackToRide;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Please try again.'**
  String get deleteAccountFailed;

  /// No description provided for @aboutPrilaTitle.
  ///
  /// In en, this message translates to:
  /// **'About Prila'**
  String get aboutPrilaTitle;

  /// No description provided for @aboutPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get aboutPrivacyPolicy;

  /// No description provided for @aboutTermsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get aboutTermsOfUse;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Licenses'**
  String get aboutLicenses;

  /// No description provided for @aboutLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This link isn\'t available right now.'**
  String get aboutLinkUnavailable;

  /// No description provided for @faqsTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQs'**
  String get faqsTitle;

  /// No description provided for @faqsTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get faqsTopics;

  /// No description provided for @ticketsButton.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get ticketsButton;

  /// No description provided for @faqHelpful.
  ///
  /// In en, this message translates to:
  /// **'Was it helpful?'**
  String get faqHelpful;

  /// No description provided for @faqYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get faqYes;

  /// No description provided for @faqNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get faqNo;

  /// No description provided for @faqThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your feedback'**
  String get faqThanks;

  /// No description provided for @raiseTicket.
  ///
  /// In en, this message translates to:
  /// **'Raise a Ticket'**
  String get raiseTicket;

  /// No description provided for @helplineCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get helplineCall;

  /// No description provided for @helplineWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get helplineWhatsApp;

  /// No description provided for @myConversationsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Conversations'**
  String get myConversationsTitle;

  /// No description provided for @ticketsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tickets to show'**
  String get ticketsEmptyTitle;

  /// No description provided for @ticketsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tickets that you raise in future will be shown here'**
  String get ticketsEmptyBody;

  /// No description provided for @ticketsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your tickets.'**
  String get ticketsLoadError;

  /// No description provided for @ticketStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get ticketStatusOpen;

  /// No description provided for @ticketStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get ticketStatusResolved;

  /// No description provided for @ticketReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Prila support replied'**
  String get ticketReplyLabel;

  /// No description provided for @ticketCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get ticketCategoryOther;

  /// No description provided for @ticketCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get ticketCategoryLabel;

  /// No description provided for @ticketSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get ticketSubjectLabel;

  /// No description provided for @ticketDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Describe your issue'**
  String get ticketDescriptionLabel;

  /// No description provided for @ticketSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get ticketSubmit;

  /// No description provided for @ticketRaised.
  ///
  /// In en, this message translates to:
  /// **'Ticket raised. We will get back to you soon.'**
  String get ticketRaised;

  /// No description provided for @ticketRaiseFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t raise your ticket. Please try again.'**
  String get ticketRaiseFailed;

  /// No description provided for @ticketFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get ticketFieldRequired;

  /// No description provided for @faqTopicRides.
  ///
  /// In en, this message translates to:
  /// **'Rides & Fares'**
  String get faqTopicRides;

  /// No description provided for @faqTopicAccount.
  ///
  /// In en, this message translates to:
  /// **'Account & App'**
  String get faqTopicAccount;

  /// No description provided for @faqTopicReferrals.
  ///
  /// In en, this message translates to:
  /// **'Referrals & Coupons'**
  String get faqTopicReferrals;

  /// No description provided for @faqTopicSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety & Emergency'**
  String get faqTopicSafety;

  /// No description provided for @faqRides1Q.
  ///
  /// In en, this message translates to:
  /// **'How is my fare decided?'**
  String get faqRides1Q;

  /// No description provided for @faqRides1A.
  ///
  /// In en, this message translates to:
  /// **'The fare is calculated by Prila\'s servers for your route.\nIt depends on distance, time of day, demand and traffic.\nYou see the fare before you confirm the ride.'**
  String get faqRides1A;

  /// No description provided for @faqRides2Q.
  ///
  /// In en, this message translates to:
  /// **'How do I cancel a ride?'**
  String get faqRides2Q;

  /// No description provided for @faqRides2A.
  ///
  /// In en, this message translates to:
  /// **'Open the ride and tap Cancel.\nPick a reason and confirm.\nCancelling after a pilot is close may carry a fee.'**
  String get faqRides2A;

  /// No description provided for @faqRides3Q.
  ///
  /// In en, this message translates to:
  /// **'What if no pilot is found?'**
  String get faqRides3Q;

  /// No description provided for @faqRides3A.
  ///
  /// In en, this message translates to:
  /// **'We keep searching for a short time.\nIf nobody accepts, the ride ends with no charge.\nYou can try again or change the pickup point.'**
  String get faqRides3A;

  /// No description provided for @faqAccount1Q.
  ///
  /// In en, this message translates to:
  /// **'How do I update my profile?'**
  String get faqAccount1Q;

  /// No description provided for @faqAccount1A.
  ///
  /// In en, this message translates to:
  /// **'Go to Account, then Settings, then Profile.\nEdit your name and details and save.\nDate of birth can only be changed via Support.'**
  String get faqAccount1A;

  /// No description provided for @faqAccount2Q.
  ///
  /// In en, this message translates to:
  /// **'How do I change the language or theme?'**
  String get faqAccount2Q;

  /// No description provided for @faqAccount2A.
  ///
  /// In en, this message translates to:
  /// **'Open the Account tab.\nUnder App & More, choose Language or Dark Mode.\nYour choice is remembered.'**
  String get faqAccount2A;

  /// No description provided for @faqAccount3Q.
  ///
  /// In en, this message translates to:
  /// **'How do I delete my account?'**
  String get faqAccount3Q;

  /// No description provided for @faqAccount3A.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings and tap Delete Account.\nDeletion is permanent and cannot be undone.\nYou cannot delete while a ride is in progress.'**
  String get faqAccount3A;

  /// No description provided for @faqReferrals1Q.
  ///
  /// In en, this message translates to:
  /// **'How does Refer & Earn work?'**
  String get faqReferrals1Q;

  /// No description provided for @faqReferrals1A.
  ///
  /// In en, this message translates to:
  /// **'Share your referral code with friends.\nThey enter it when they sign up.\nYou both get rewards after their first ride.'**
  String get faqReferrals1A;

  /// No description provided for @faqReferrals2Q.
  ///
  /// In en, this message translates to:
  /// **'How do I use a coupon?'**
  String get faqReferrals2Q;

  /// No description provided for @faqReferrals2A.
  ///
  /// In en, this message translates to:
  /// **'Open Wallet and tap Promotions.\nTap Apply on a code you like.\nThe discount shows in the fare before you book.'**
  String get faqReferrals2A;

  /// No description provided for @faqReferrals3Q.
  ///
  /// In en, this message translates to:
  /// **'Why was my coupon not applied?'**
  String get faqReferrals3Q;

  /// No description provided for @faqReferrals3A.
  ///
  /// In en, this message translates to:
  /// **'The code may have expired or reached its limit.\nSome codes work only on certain services or first rides.\nCheck the code\'s terms and try again.'**
  String get faqReferrals3A;

  /// No description provided for @faqSafety1Q.
  ///
  /// In en, this message translates to:
  /// **'What should I do in an emergency?'**
  String get faqSafety1Q;

  /// No description provided for @faqSafety1A.
  ///
  /// In en, this message translates to:
  /// **'Use the SOS button during your ride.\nIt alerts Prila Safety with your live location and lets you call emergency services.\nIf you are in danger, call your local emergency number immediately.'**
  String get faqSafety1A;

  /// No description provided for @faqSafety2Q.
  ///
  /// In en, this message translates to:
  /// **'How can I verify my pilot?'**
  String get faqSafety2Q;

  /// No description provided for @faqSafety2A.
  ///
  /// In en, this message translates to:
  /// **'Check the pilot\'s name, photo and vehicle number in the app.\nShare the ride OTP only after the details match.\nReport any mismatch through a ticket.'**
  String get faqSafety2A;

  /// No description provided for @faqSafety3Q.
  ///
  /// In en, this message translates to:
  /// **'I left an item in the vehicle.'**
  String get faqSafety3Q;

  /// No description provided for @faqSafety3A.
  ///
  /// In en, this message translates to:
  /// **'Open the trip in My Rides to find the pilot details.\nCall the helpline and we will help you reach the pilot.\nYou can also raise a ticket.'**
  String get faqSafety3A;

  /// No description provided for @loginHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Need help signing in?'**
  String get loginHelpTitle;

  /// No description provided for @loginHelpOtpHeading.
  ///
  /// In en, this message translates to:
  /// **'Not getting your OTP?'**
  String get loginHelpOtpHeading;

  /// No description provided for @loginHelpOtp1.
  ///
  /// In en, this message translates to:
  /// **'Check that your mobile number is correct.'**
  String get loginHelpOtp1;

  /// No description provided for @loginHelpOtp2.
  ///
  /// In en, this message translates to:
  /// **'Make sure you have network signal and wait a minute.'**
  String get loginHelpOtp2;

  /// No description provided for @loginHelpOtp3.
  ///
  /// In en, this message translates to:
  /// **'Tap Resend OTP after the timer ends.'**
  String get loginHelpOtp3;

  /// No description provided for @loginHelpOtp4.
  ///
  /// In en, this message translates to:
  /// **'Do not share your OTP with anyone.'**
  String get loginHelpOtp4;

  /// No description provided for @loginHelpHours.
  ///
  /// In en, this message translates to:
  /// **'Support hours'**
  String get loginHelpHours;

  /// No description provided for @callSupport.
  ///
  /// In en, this message translates to:
  /// **'Call Support'**
  String get callSupport;

  /// No description provided for @whatsAppSupport.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Support'**
  String get whatsAppSupport;

  /// No description provided for @liveHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help on this trip'**
  String get liveHelpTitle;

  /// No description provided for @shareLiveTrip.
  ///
  /// In en, this message translates to:
  /// **'Share Live Trip'**
  String get shareLiveTrip;

  /// No description provided for @callHelpline.
  ///
  /// In en, this message translates to:
  /// **'Call Helpline'**
  String get callHelpline;

  /// No description provided for @emergencyCall.
  ///
  /// In en, this message translates to:
  /// **'Emergency {number}'**
  String emergencyCall(String number);

  /// No description provided for @helpWhatsAppRideMessage.
  ///
  /// In en, this message translates to:
  /// **'Hi Prila, I need help with my ride (ID: {rideId}).'**
  String helpWhatsAppRideMessage(String rideId);

  /// No description provided for @helpRideIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Ride ID'**
  String get helpRideIdLabel;

  /// No description provided for @appShortcuts.
  ///
  /// In en, this message translates to:
  /// **'App shortcuts'**
  String get appShortcuts;

  /// No description provided for @appShortcutsSub.
  ///
  /// In en, this message translates to:
  /// **'Create shortcuts on home launcher'**
  String get appShortcutsSub;

  /// No description provided for @shortcutBookRide.
  ///
  /// In en, this message translates to:
  /// **'Book a Ride'**
  String get shortcutBookRide;

  /// No description provided for @shortcutRideHome.
  ///
  /// In en, this message translates to:
  /// **'Ride to Home'**
  String get shortcutRideHome;

  /// No description provided for @shortcutRideWork.
  ///
  /// In en, this message translates to:
  /// **'Ride to Work'**
  String get shortcutRideWork;

  /// No description provided for @shortcutYourRides.
  ///
  /// In en, this message translates to:
  /// **'Your Rides'**
  String get shortcutYourRides;

  /// No description provided for @shortcutFavEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favourites added yet'**
  String get shortcutFavEmptyTitle;

  /// No description provided for @shortcutFavEmptySub.
  ///
  /// In en, this message translates to:
  /// **'Add a favourite place first to create a 1-tap shortcut on your home screen.'**
  String get shortcutFavEmptySub;

  /// No description provided for @shortcutAddFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add Favourite'**
  String get shortcutAddFavourite;

  /// No description provided for @shortcutAddAnother.
  ///
  /// In en, this message translates to:
  /// **'+ Add Another Favourite'**
  String get shortcutAddAnother;

  /// No description provided for @shortcutPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get shortcutPin;

  /// No description provided for @shortcutPinRequested.
  ///
  /// In en, this message translates to:
  /// **'Shortcut requested. Confirm it on your home screen.'**
  String get shortcutPinRequested;

  /// No description provided for @shortcutUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Your launcher can\'t pin shortcuts. Long-press the Prila app icon for quick actions instead.'**
  String get shortcutUnsupported;

  /// No description provided for @shortcutPinError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the shortcut. Long-press the Prila app icon for quick actions instead.'**
  String get shortcutPinError;

  /// No description provided for @shortcutNote.
  ///
  /// In en, this message translates to:
  /// **'You can also long-press the Prila app icon for quick access.'**
  String get shortcutNote;

  /// No description provided for @shortcutPlaceGone.
  ///
  /// In en, this message translates to:
  /// **'That place is no longer saved. Search for your destination instead.'**
  String get shortcutPlaceGone;

  /// No description provided for @creditsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available Prila Credits'**
  String get creditsAvailable;

  /// No description provided for @creditsExpiresOn.
  ///
  /// In en, this message translates to:
  /// **'{amount} expires on {date}'**
  String creditsExpiresOn(String amount, String date);

  /// No description provided for @creditsNote.
  ///
  /// In en, this message translates to:
  /// **'Cashback & ride refunds appear here · Referral rewards are issued as Coupons'**
  String get creditsNote;

  /// No description provided for @creditsViewCoupons.
  ///
  /// In en, this message translates to:
  /// **'View Coupons'**
  String get creditsViewCoupons;

  /// No description provided for @creditsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get creditsFilterAll;

  /// No description provided for @creditsFilterEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get creditsFilterEarned;

  /// No description provided for @creditsFilterUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get creditsFilterUsed;

  /// No description provided for @creditsActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get creditsActivity;

  /// No description provided for @creditsKindReferral.
  ///
  /// In en, this message translates to:
  /// **'Referral reward'**
  String get creditsKindReferral;

  /// No description provided for @creditsKindCashback.
  ///
  /// In en, this message translates to:
  /// **'Cashback'**
  String get creditsKindCashback;

  /// No description provided for @creditsKindRideDiscount.
  ///
  /// In en, this message translates to:
  /// **'Ride discount applied'**
  String get creditsKindRideDiscount;

  /// No description provided for @creditsKindEarned.
  ///
  /// In en, this message translates to:
  /// **'Credits added'**
  String get creditsKindEarned;

  /// No description provided for @creditsKindUsed.
  ///
  /// In en, this message translates to:
  /// **'Credits used'**
  String get creditsKindUsed;

  /// No description provided for @creditsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No credit activity yet'**
  String get creditsEmptyTitle;

  /// No description provided for @creditsEmptySub.
  ///
  /// In en, this message translates to:
  /// **'Referral rewards are added to your Coupons. Cashback and refunds will show up here.'**
  String get creditsEmptySub;

  /// No description provided for @creditsFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this view yet.'**
  String get creditsFilterEmpty;

  /// No description provided for @sosEmergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get sosEmergencyTitle;

  /// No description provided for @sosEmergencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'We alert Prila Safety with your live location.'**
  String get sosEmergencySubtitle;

  /// No description provided for @sosCountdown.
  ///
  /// In en, this message translates to:
  /// **'Sending SOS alert in {seconds}s…'**
  String sosCountdown(int seconds);

  /// No description provided for @sosSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send SOS Alert Now'**
  String get sosSendNow;

  /// No description provided for @sosSending.
  ///
  /// In en, this message translates to:
  /// **'Sending SOS alert…'**
  String get sosSending;

  /// No description provided for @sosSentLive.
  ///
  /// In en, this message translates to:
  /// **'SOS sent · Sharing live location with Prila Safety'**
  String get sosSentLive;

  /// No description provided for @sosCallEmergency.
  ///
  /// In en, this message translates to:
  /// **'Call Emergency ({number})'**
  String sosCallEmergency(String number);

  /// No description provided for @sosCallSafety.
  ///
  /// In en, this message translates to:
  /// **'Call Prila Safety Support'**
  String get sosCallSafety;

  /// No description provided for @sosShareLocation.
  ///
  /// In en, this message translates to:
  /// **'Share Live Location (WhatsApp / SMS)'**
  String get sosShareLocation;

  /// No description provided for @sosStopSharing.
  ///
  /// In en, this message translates to:
  /// **'I\'m safe, stop sharing'**
  String get sosStopSharing;

  /// No description provided for @sosLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off, so we can\'t share where you are. Turn on GPS, or call emergency below.'**
  String get sosLocationOff;

  /// No description provided for @sosLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is needed to share where you are. Allow it, or call emergency below.'**
  String get sosLocationDenied;

  /// No description provided for @sosLocationDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for Prila. Enable it in app settings, or call emergency below.'**
  String get sosLocationDeniedForever;

  /// No description provided for @sosLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your location yet. Try again, or call emergency below.'**
  String get sosLocationUnavailable;

  /// No description provided for @sosSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the SOS alert. Try again, or call emergency below.'**
  String get sosSendFailed;

  /// No description provided for @sosShareMessage.
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY: I need help on my Prila ride. Live location: {link}'**
  String sosShareMessage(String link);

  /// No description provided for @sosSharePilot.
  ///
  /// In en, this message translates to:
  /// **'Pilot: {pilot}'**
  String sosSharePilot(String pilot);

  /// No description provided for @sosShareCopied.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open WhatsApp or SMS. The message was copied instead.'**
  String get sosShareCopied;

  /// No description provided for @sosShareWithContact.
  ///
  /// In en, this message translates to:
  /// **'Share live location with {name}'**
  String sosShareWithContact(String name);

  /// No description provided for @sosContactDefaultName.
  ///
  /// In en, this message translates to:
  /// **'your emergency contact'**
  String get sosContactDefaultName;

  /// No description provided for @sosGateTitle.
  ///
  /// In en, this message translates to:
  /// **'Need emergency help?'**
  String get sosGateTitle;

  /// No description provided for @sosGateHelper.
  ///
  /// In en, this message translates to:
  /// **'Slide, and the SOS alert goes out in {seconds} seconds. You can cancel before then.'**
  String sosGateHelper(int seconds);

  /// No description provided for @sosGateNothingSent.
  ///
  /// In en, this message translates to:
  /// **'Just checking? Close this. Nothing has been sent.'**
  String get sosGateNothingSent;

  /// No description provided for @sosGateSlide.
  ///
  /// In en, this message translates to:
  /// **'Slide to start SOS'**
  String get sosGateSlide;

  /// No description provided for @sosGateSlideHint.
  ///
  /// In en, this message translates to:
  /// **'Starts the SOS alert. You can cancel before it is sent.'**
  String get sosGateSlideHint;

  /// No description provided for @sosGateTapInstead.
  ///
  /// In en, this message translates to:
  /// **'Can\'t slide? Tap here'**
  String get sosGateTapInstead;

  /// No description provided for @sosGateTapConfirm.
  ///
  /// In en, this message translates to:
  /// **'Yes, start SOS'**
  String get sosGateTapConfirm;

  /// No description provided for @updateContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Still can\'t update? Contact Prila support and we\'ll help you.'**
  String get updateContactSupport;

  /// No description provided for @errorSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again'**
  String get errorSignInAgain;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment and try again.'**
  String get errorTooManyRequests;

  /// Screen-reader label of an image-only Home promo
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get promoImageLabel;

  /// Screen-reader label of the close (x) button on the Home promo
  ///
  /// In en, this message translates to:
  /// **'Hide this offer'**
  String get promoDismiss;

  /// Delete-account confirmation when the phone's one-time restore was already used
  ///
  /// In en, this message translates to:
  /// **'Your account will be closed immediately and permanently. Your one-time restore has already been used, so this account can never be restored again.'**
  String get settingsDeleteAccountBodyPermanent;

  /// No description provided for @accountDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get accountDeletedTitle;

  /// No description provided for @accountDeletedRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'You cannot get it back automatically—if you want to request it back, please email our support team. This restore can only be done once.'**
  String get accountDeletedRestoreBody;

  /// No description provided for @accountPermanentlyDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account permanently deleted'**
  String get accountPermanentlyDeletedTitle;

  /// No description provided for @accountPermanentlyDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'Because your one-time restore request was already used, this account cannot be restored again.'**
  String get accountPermanentlyDeletedBody;

  /// No description provided for @accountDeletedEmailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get accountDeletedEmailSupport;

  /// No description provided for @accountDeletedDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get accountDeletedDone;

  /// No description provided for @accountDeletedOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get accountDeletedOk;

  /// No description provided for @accountDeletedCopyEmail.
  ///
  /// In en, this message translates to:
  /// **'Copy email address'**
  String get accountDeletedCopyEmail;

  /// No description provided for @accountDeletedEmailCopied.
  ///
  /// In en, this message translates to:
  /// **'Email address copied'**
  String get accountDeletedEmailCopied;

  /// No description provided for @accountDeletedNoMailApp.
  ///
  /// In en, this message translates to:
  /// **'No email app found. We copied the support email address: paste it into any email app.'**
  String get accountDeletedNoMailApp;

  /// Inline error under the OTP boxes when the number belongs to a deleted account
  ///
  /// In en, this message translates to:
  /// **'This account was deleted.'**
  String get accountDeletedLoginError;

  /// Pre-filled body of the account-restore email (subject stays in English)
  ///
  /// In en, this message translates to:
  /// **'Hi Prila Support,\n\nPlease restore my deleted Prila account.\nRegistered phone number: {phone}\n\nThank you.'**
  String accountRestoreEmailBody(String phone);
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
      <String>['en', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
