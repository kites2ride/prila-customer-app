// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Prila';

  @override
  String hello(String name) {
    return 'Hello, $name';
  }

  @override
  String get continueCta => 'Continue';

  @override
  String get phoneLoginTitle => 'Enter your phone number';

  @override
  String get phoneLoginSubtitle => 'We\'ll send a one-time password';

  @override
  String get phoneHint => '10-digit mobile number';

  @override
  String get sendOtp => 'Send OTP';

  @override
  String get otpTitle => 'Enter OTP';

  @override
  String otpSubtitle(String phone) {
    return 'Code sent to $phone';
  }

  @override
  String get verifyOtp => 'Verify';

  @override
  String get permissionsTitle => 'Allow location & notifications';

  @override
  String get permissionsBody =>
      'Prila needs your location to find nearby pilots and send trip updates.';

  @override
  String get allowPermissions => 'Allow access';

  @override
  String get skipForNow => 'Not now';

  @override
  String get maintenanceTitle => 'We\'ll be right back';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateOptionalTitle => 'Update available';

  @override
  String get updateNow => 'Update now';

  @override
  String get later => 'Later';

  @override
  String get homeTitle => 'Home';

  @override
  String get myRides => 'My Rides';

  @override
  String get wallet => 'Wallet';

  @override
  String get account => 'Account';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get language => 'Language';

  @override
  String get logOut => 'Log Out';

  @override
  String get retry => 'Retry';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get emptyGeneric => 'Nothing here yet';

  @override
  String get bikeRide => 'Bike Ride';

  @override
  String get autoRide => 'Auto Ride';

  @override
  String get parcelLogistics => 'Parcel / Logistics';

  @override
  String get findRide => 'Find Ride';

  @override
  String get profileSetupTitle => 'Complete your profile';

  @override
  String get nameHint => 'Your name';

  @override
  String get save => 'Save';

  @override
  String get notifications => 'Notifications';

  @override
  String get support => 'Support';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get pickup => 'Pickup';

  @override
  String get drop => 'Drop';

  @override
  String get pickupHint => 'Pickup location';

  @override
  String get dropHint => 'Where to?';

  @override
  String get couponCode => 'Coupon code';

  @override
  String get prilaShakti => 'Prila Shakti';

  @override
  String get prilaShaktiHint => 'Match with female pilots only';

  @override
  String get fareEstimate => 'Fare estimate';

  @override
  String get discount => 'Discount';

  @override
  String get cashOnly => 'Pay cash to pilot';

  @override
  String get getEstimate => 'Get estimate';

  @override
  String get refreshEstimate => 'Refresh estimate';

  @override
  String get yourRide => 'Your ride';

  @override
  String get statusSearching => 'Finding a pilot…';

  @override
  String get statusPilotComing => 'Pilot on the way';

  @override
  String get statusPilotArrived => 'Pilot arrived';

  @override
  String get statusInProgress => 'Trip in progress';

  @override
  String get statusCompleted => 'Trip completed';

  @override
  String get statusNoPilot => 'No pilots nearby';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get searchingPilots => 'Looking for nearby pilots';

  @override
  String get shareOtp => 'Share this OTP with your pilot to start';

  @override
  String get fare => 'Fare';

  @override
  String get rateRide => 'Rate ride';

  @override
  String get cancelRide => 'Cancel ride';

  @override
  String get backHome => 'Back to home';

  @override
  String get howWasRide => 'How was your ride?';

  @override
  String get submitRating => 'Submit rating';

  @override
  String get noRidesYet => 'No rides yet — book your first trip';

  @override
  String get activeRideBanner => 'Active ride';

  @override
  String get couponsOn => 'Coupons available';

  @override
  String get studentCoupon => 'Student offer';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get shareTrip => 'Share trip';

  @override
  String get shareTripCopied => 'Share link ready';

  @override
  String get sos => 'SOS';

  @override
  String get sosSent => 'Help alert sent';

  @override
  String get notHereYetTitle => 'We\'re not here yet';

  @override
  String get notHereYetAction => 'Try another location';

  @override
  String get whereTo => 'Where to?';

  @override
  String get searchPickupHint => 'Pickup location';

  @override
  String get searchDropHint => 'Where are you going?';

  @override
  String get currentLocation => 'Current location';

  @override
  String get useCurrentLocation => 'Use current location';

  @override
  String get setOnMap => 'Set location on map';

  @override
  String get savedHome => 'Home';

  @override
  String get savedWork => 'Work';

  @override
  String get saveAsHome => 'Save as Home';

  @override
  String get saveAsWork => 'Save as Work';

  @override
  String get savedPlaceDone => 'Saved';

  @override
  String get recentPlaces => 'Recent places';

  @override
  String get noPlacesFound =>
      'No places found. Try another name or set it on the map.';

  @override
  String get searchUnavailable =>
      'Search isn\'t working right now. You can set the place on the map.';

  @override
  String get noInternet => 'No internet connection';

  @override
  String get locationOffTitle => 'Your phone\'s location is off';

  @override
  String get turnOnLocation => 'Turn on';

  @override
  String get allowLocation => 'Allow';

  @override
  String get openSettings => 'Settings';

  @override
  String get locationNeeded =>
      'Allow location so we can pick you up from where you are.';

  @override
  String get swapPlaces => 'Swap pickup and drop';

  @override
  String get poweredByGoogle => 'Powered by Google';

  @override
  String get setPickupTitle => 'Set your pickup point';

  @override
  String get setDropTitle => 'Set your drop point';

  @override
  String get confirmPickup => 'Confirm pickup';

  @override
  String get confirmDrop => 'Confirm drop';

  @override
  String get pinnedLocation => 'Pinned location';

  @override
  String get findingAddress => 'Finding address…';

  @override
  String get addressUnavailable =>
      'Couldn\'t get the address. Move the pin a little to try again.';

  @override
  String get myLocation => 'My location';

  @override
  String bookService(String service) {
    return 'Book $service';
  }

  @override
  String tripSummary(String km, String min) {
    return '$km km · $min min';
  }

  @override
  String get cash => 'Cash';

  @override
  String get apply => 'Apply';

  @override
  String get recenter => 'Show pilot';

  @override
  String pilotEtaMin(String min) {
    return 'Arriving in $min min';
  }

  @override
  String get mapLoadFailed =>
      'The map couldn\'t load. Check your internet and try again.';

  @override
  String get pilotCancelledFinding =>
      'Your pilot cancelled. Finding you another pilot…';

  @override
  String get yourPilot => 'Your pilot';

  @override
  String get whoPays => 'Who pays?';

  @override
  String get payAtPickup => 'Pay at pickup';

  @override
  String get payAtPickupHint => 'Sender pays the pilot at pickup';

  @override
  String get payAtDrop => 'Pay at drop';

  @override
  String get payAtDropHint => 'Receiver pays the pilot at drop';

  @override
  String payAtPickupLine(String amount) {
    return 'Pay $amount to the pilot at pickup';
  }

  @override
  String payAtDropLine(String amount) {
    return 'Receiver pays $amount to the pilot at drop';
  }

  @override
  String get vehicleBike => 'Bike';

  @override
  String get vehicleAuto => 'Auto';

  @override
  String get vehicleParcel => 'Parcel';

  @override
  String get vehicleLogistics => 'Logistics';

  @override
  String get fareNight => 'Night fare';

  @override
  String get fareRushHour => 'Rush hour';

  @override
  String get fareHighDemand => 'High demand';

  @override
  String get fareTraffic => 'Heavy traffic';

  @override
  String fareTimesNormal(String x) {
    return '$x× the normal fare';
  }

  @override
  String get acctSecApp => 'App';

  @override
  String get acctSoon => 'Soon';

  @override
  String get acctSoonTitle => 'Coming soon';

  @override
  String get acctSoonBody =>
      'We\'re building this for you. It will appear here the moment it\'s ready.';

  @override
  String get nowLabel => 'Now';

  @override
  String get serviceSubtitleBike => 'Beat traffic';

  @override
  String get serviceSubtitleAuto => 'Quick commute';

  @override
  String get serviceSubtitleParcel => 'Send packages';

  @override
  String get serviceSubtitleLogistics => 'Mini trucks';

  @override
  String get filterAll => 'All';

  @override
  String get filterCompleted => 'Completed';

  @override
  String get filterCancelled => 'Cancelled';

  @override
  String get rebook => 'Rebook';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get pillPaid => 'Paid';

  @override
  String get pillCompleted => 'Completed';

  @override
  String get pillNoPilot => 'No pilot';

  @override
  String get savedPlaces => 'Saved Places';

  @override
  String get noSavedPlaces =>
      'No saved places yet. Save Home or Work while searching.';

  @override
  String get sosHint => 'Emergency contacts & live share';

  @override
  String get pickupFrom => 'Pickup from';

  @override
  String get ridesTab => 'Activity';

  @override
  String get badgeFastest => 'Fastest';

  @override
  String get addPlace => 'Add Place';

  @override
  String get hintSearchHome => 'Search Home...';

  @override
  String get hintSearchWork => 'Search Work...';

  @override
  String get hintRailway => 'Railway Station...';

  @override
  String get hintBusStand => 'Bus Stand...';

  @override
  String get prilaCredits => 'Prila Credits';

  @override
  String get creditsHint =>
      'Earned from referrals & cashback • Auto-applies on rides';

  @override
  String get paymentMethods => 'Payment methods';

  @override
  String get upiScanPay => 'UPI Scan and Pay';

  @override
  String get upiScanPayHint => 'Pay driver via any UPI app';

  @override
  String get cashHint => 'Pay directly after ride';

  @override
  String get promotionsReferrals => 'Promotions & Referrals';

  @override
  String get promotions => 'Promotions';

  @override
  String get addPromoCode => 'Add promo code';

  @override
  String get addReferralCode => 'Add referral code';

  @override
  String get referralHint => 'Got an invite code from a friend?';

  @override
  String get promoInputHint => 'Enter code e.g. PRILA15';

  @override
  String get referralInputHint => 'Enter invite code';

  @override
  String get applyCode => 'Apply Code';

  @override
  String get noPromos => 'No promotions right now. Check back soon.';

  @override
  String get promoSaved => 'Code saved. It is applied when you book.';

  @override
  String get promoNotAvailable => 'Promo codes are not available yet.';

  @override
  String get referralApplied => 'Referral code added.';

  @override
  String get referralNotAvailable => 'Referral codes are not available yet.';

  @override
  String get codeInvalid => 'That code didn\'t work. Check it and try again.';

  @override
  String get helpTitle => 'Help';

  @override
  String get safetySos => 'Safety & SOS';

  @override
  String get inviteFriendsTitle => 'Invite friends to Prila';

  @override
  String inviteFriendsSub(String amount) {
    return 'Get ₹$amount Prila Credits when they take their first ride';
  }

  @override
  String get shareCode => 'Share code →';

  @override
  String get referEarnTitle => 'Refer & Earn';

  @override
  String get yourReferralCode => 'Your referral code';

  @override
  String get copyCode => 'Copy';

  @override
  String get codeCopied => 'Code copied';

  @override
  String get shareWhatsApp => 'Share on WhatsApp';

  @override
  String get referralSoon => 'Your invite code will appear here soon.';

  @override
  String get activePromosTitle => 'You have active promos';

  @override
  String get activePromosSub =>
      'We\'ll automatically apply the one that saves you the most';

  @override
  String get appAndMore => 'App & More';

  @override
  String get earnTitle => 'Earn by driving or delivering';

  @override
  String get earnSub => 'Join as a Prila Captain';

  @override
  String get languageTitle => 'Choose language';

  @override
  String get langEnglish => 'English';

  @override
  String get langTelugu => 'తెలుగు';

  @override
  String get riderDefaultName => 'Rider';

  @override
  String get creditHistoryEmpty => 'No credit activity yet.';

  @override
  String get inviteFriendsSubGeneric =>
      'Share Prila with friends and earn Prila Credits';

  @override
  String inviteShareText(String code) {
    return 'Join me on Prila! Use my code $code when you sign up.';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileName => 'Name';

  @override
  String get profilePhone => 'Phone number';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileGender => 'Gender';

  @override
  String get profileDob => 'Date of birth';

  @override
  String get profileMemberSince => 'Member since';

  @override
  String get profileEmergency => 'Emergency contact';

  @override
  String get addGender => 'Add gender';

  @override
  String get addEmail => 'Add email';

  @override
  String get fieldRequired => 'Required';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderOther => 'Other';

  @override
  String get profileNameHint => 'Full name';

  @override
  String get nameInvalid => 'Enter your name (2–60 characters)';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get emailInvalid => 'Enter a valid email address';

  @override
  String get editName => 'Edit name';

  @override
  String get editEmail => 'Edit email';

  @override
  String get selectGender => 'Select gender';

  @override
  String get selectDob => 'Date of birth';

  @override
  String get emergencyContactName => 'Contact name';

  @override
  String get emergencyContactPhone => '10-digit mobile number';

  @override
  String get emergencyHint =>
      'We will share your live trip with this person when you press SOS.';

  @override
  String get emergencyPhoneInvalid => 'Enter a valid 10-digit mobile number';

  @override
  String get profileSaved => 'Saved';

  @override
  String get notSet => 'Not set';

  @override
  String get helpUnavailable => 'Support is not available right now';

  @override
  String get tripDetails => 'Trip details';

  @override
  String tripWith(String service, String driver) {
    return '$service with $driver';
  }

  @override
  String get receipt => 'Receipt';

  @override
  String get invoice => 'Invoice';

  @override
  String get invoiceSoon => 'Invoices are not available yet';

  @override
  String get fareBreakdown => 'Fare breakdown';

  @override
  String get baseFare => 'Base fare';

  @override
  String get distanceFare => 'Distance';

  @override
  String get timeFare => 'Time';

  @override
  String get waitingFare => 'Waiting';

  @override
  String get promoDiscount => 'Promo discount';

  @override
  String get platformFee => 'Platform fee';

  @override
  String get totalPaid => 'Total paid';

  @override
  String get paymentMethodLabel => 'Payment method';

  @override
  String get payUpi => 'UPI';

  @override
  String get noTip => 'No tip added';

  @override
  String get addTip => 'Add tip';

  @override
  String get tipSoon => 'Tipping is coming soon';

  @override
  String get noRating => 'No rating';

  @override
  String ratedStars(int n) {
    return 'Rated $n ★';
  }

  @override
  String get getHelpRide => 'Get help with this ride';

  @override
  String get getHelpRideSub => 'Report an issue, lost item, or fare question';

  @override
  String get tripLoadFailed => 'Could not load this trip';

  @override
  String get mapUnavailable => 'Map not available for this trip';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle => 'Profile, favourites, dark mode & logout';

  @override
  String get settingsGeneral => 'GENERAL';

  @override
  String get settingsOthers => 'OTHERS';

  @override
  String get favourites => 'Favourites';

  @override
  String get manageFavourites => 'Manage favourite locations';

  @override
  String get about => 'About';

  @override
  String get logout => 'Logout';

  @override
  String get cancel => 'Cancel';

  @override
  String get logoutConfirmTitle => 'Log out?';

  @override
  String get logoutConfirmBody =>
      'You will need to sign in again with your phone number.';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently removes your account, ride history and saved places. This cannot be undone. Our support team will verify and complete the deletion.';

  @override
  String get deleteAccountContinue => 'Contact support';

  @override
  String get addressRetry =>
      'Couldn\'t find an address for this spot. Move the pin a little and try again.';

  @override
  String get phoneWhatsYourNumber => 'What\'s your number?';

  @override
  String get phoneEnterHint => 'Enter 10-digit number';

  @override
  String get next => 'Next';

  @override
  String get consentPrefix =>
      'By continuing, you confirm that you are 18 years of age and agree to the ';

  @override
  String get consentAnd => ' and ';

  @override
  String get termsLabel => 'Terms & Conditions';

  @override
  String get privacyLabel => 'Privacy Policy';

  @override
  String get legalUnavailable => 'This page is not available right now.';

  @override
  String tripMinDrop(String min, String time) {
    return '$min min · Drop $time';
  }

  @override
  String get addStop => 'Add stop';

  @override
  String get addStopSoon => 'Multiple stops are coming soon';

  @override
  String get offers => 'Offers';

  @override
  String get offersTitle => 'Offers & promo codes';

  @override
  String get noOffers => 'No offers right now';

  @override
  String get removeOffer => 'Remove offer';

  @override
  String seatsCount(int n) {
    return '$n seats';
  }

  @override
  String payCashAmount(String amount) {
    return 'Pay $amount in cash';
  }

  @override
  String payUpiAmount(String amount) {
    return 'Pay $amount by UPI';
  }

  @override
  String paidAmount(String amount) {
    return 'Paid $amount';
  }

  @override
  String promoCovered(String amount) {
    return 'Prila covered $amount with your promo';
  }

  @override
  String get youPayLabel => 'You pay';

  @override
  String get doneAction => 'Done';

  @override
  String get searchAgain => 'Search again';

  @override
  String get noPilotsBody =>
      'All nearby pilots are busy right now. Try again in a moment.';

  @override
  String get ratingWhatWentWell => 'What went well?';

  @override
  String get ratingWhatWentWrong => 'What went wrong?';

  @override
  String get ratingTagPolite => 'Polite';

  @override
  String get ratingTagSafe => 'Safe driving';

  @override
  String get ratingTagOnTime => 'On time';

  @override
  String get ratingTagClean => 'Clean vehicle';

  @override
  String get ratingTagKnewRoute => 'Knew the route';

  @override
  String get ratingTagRude => 'Rude';

  @override
  String get ratingTagUnsafe => 'Unsafe driving';

  @override
  String get ratingTagExtraMoney => 'Asked extra money';

  @override
  String get ratingTagLate => 'Late';

  @override
  String get ratingTagDirty => 'Dirty vehicle';

  @override
  String get ratingTagWrongRoute => 'Wrong route';

  @override
  String get boostTitle => 'Raise your fare to find a pilot faster';

  @override
  String get boostHint => 'The extra goes straight to your pilot.';

  @override
  String boostChip(String amount) {
    return '+$amount';
  }

  @override
  String get fareBoost => 'Fare boost';

  @override
  String get cancelRequestTitle => 'Cancel ride request?';

  @override
  String get cancelRequestSubtitle => 'No cancellation fee will be charged.';

  @override
  String get keepSearching => 'Keep searching';

  @override
  String get yesCancelRequest => 'Yes, cancel request';

  @override
  String get cancelWhyTitle => 'Why do you want to cancel?';

  @override
  String get cancelFreePill => 'Free cancellation';

  @override
  String cancelFeePill(String fee) {
    return '₹$fee cancellation fee applies';
  }

  @override
  String get cancelReasonLongWait => 'Expected a shorter wait time';

  @override
  String get cancelReasonNotMoving => 'Captain is not moving towards pickup';

  @override
  String get cancelReasonAskedCancel => 'Captain asked me to cancel';

  @override
  String get cancelReasonExtraMoney =>
      'Captain asked for extra money / cash only';

  @override
  String get cancelReasonUnreachable => 'Unable to contact Captain';

  @override
  String get cancelReasonWrongLocation =>
      'Entered wrong pickup or drop location';

  @override
  String get cancelReasonPlanChanged => 'Plan changed / Ride no longer needed';

  @override
  String get cancelReasonOther => 'Other';

  @override
  String get cancelOtherHint => 'Tell us what happened (optional)';

  @override
  String get nudgeWrongLocation =>
      'Wrong pickup or drop? You can fix it without cancelling.';

  @override
  String get editPickupDrop => 'Edit pickup / drop';

  @override
  String get nudgeUnreachable =>
      'Try calling your Captain once more before cancelling.';

  @override
  String get callCaptain => 'Call Captain';

  @override
  String get nudgeFindAnother =>
      'We\'ll release this Captain and find you a new one right away.';

  @override
  String get keepMyRide => 'Keep my ride';

  @override
  String get findAnotherCaptain => 'Find another Captain';

  @override
  String get yesCancelRide => 'Yes, cancel ride';

  @override
  String get rideCancelledSnack => 'Ride cancelled';
}
