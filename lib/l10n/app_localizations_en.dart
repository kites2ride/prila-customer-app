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
  String get profileSetupTitle => 'Set up your profile';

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
  String get findingYourPilot => 'Finding your pilot';

  @override
  String get searchStatusContacting => 'Contacting nearby pilots…';

  @override
  String get searchStatusClosest => 'Checking who\'s closest to you…';

  @override
  String get searchStatusAlmost => 'Almost there…';

  @override
  String get estimatedFare => 'Estimated fare';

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
  String get setOnMapShort => 'Set on map';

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
  String get creditsHint => 'Auto-applies from referrals & cashback';

  @override
  String get paymentMethods => 'Payment methods';

  @override
  String get upiScanPay => 'UPI Scan and Pay';

  @override
  String get upiScanPayHint => 'Pay pilot via any UPI app';

  @override
  String get cashHint => 'Pay directly after ride';

  @override
  String get creditsHistoryLink => 'History';

  @override
  String get walletDefault => 'Default';

  @override
  String get couponsSub => 'Offers & discounts for your rides';

  @override
  String get addCouponSub => 'Enter a coupon for ride discounts';

  @override
  String get couponsReferrals => 'Coupons & Referrals';

  @override
  String get coupons => 'Coupons';

  @override
  String get addCouponCode => 'Add coupon code';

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
  String get noCouponsNow => 'No coupons available right now';

  @override
  String get promoSaved => 'Code saved. It is applied when you book.';

  @override
  String get promoNotAvailable => 'Coupons are not available yet.';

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
  String get couponsAutoSub =>
      'We\'ll automatically apply the one that saves you the most';

  @override
  String get appAndMore => 'App & More';

  @override
  String get earnTitle => 'Earn by driving or delivering';

  @override
  String get earnSub => 'Join as a Prila Pilot';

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

  @override
  String get locationPromptTitle => 'Turn on location';

  @override
  String get locationPromptBody =>
      'Prila needs your location to set your pickup point and show Captains near you.';

  @override
  String get noThanks => 'No, thanks';

  @override
  String get locationGpsOffBanner =>
      'Location is off · Tap to enable for accurate pickup';

  @override
  String get locationPermissionBanner =>
      'Location permission off · Tap to allow';

  @override
  String get locationOffBanner => 'Location is off • Tap to turn on';

  @override
  String get findingLocation => 'Finding your location...';

  @override
  String get setPickupLocation => 'Set pickup location';

  @override
  String get comingSoonBadge => 'Coming Soon';

  @override
  String get comingSoonDefaultMessage => 'Launching soon in your area!';

  @override
  String get gotIt => 'Got it';

  @override
  String get servicesUnavailable =>
      'Services are currently unavailable in your area. Check back shortly.';

  @override
  String get notifPreferences => 'Notification preferences';

  @override
  String get notifRideUpdates => 'Ride updates';

  @override
  String get notifAlwaysOn => 'Always on';

  @override
  String get notifOffersPromos => 'Offers & promos';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get filterRides => 'Rides';

  @override
  String get filterOffers => 'Offers';

  @override
  String get groupToday => 'Today';

  @override
  String get groupEarlier => 'Earlier';

  @override
  String get justNow => 'now';

  @override
  String get profileChangeNumber => 'Wrong number? Log out';

  @override
  String get profileSetupSubtitle => 'A few details and you\'re ready to ride.';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get genderShaktiHelper =>
      'Female riders unlock Shakti — ride exclusively with female Captains.';

  @override
  String get dobPlaceholder => 'DD / MM / YYYY';

  @override
  String dobUnderage(String min) {
    return 'You must be $min or older to use Prila';
  }

  @override
  String get studentUnlocked => 'Student coupons unlocked!';

  @override
  String get shakthiBikeName => 'Prila Shakthi Bike';

  @override
  String get shakthiAutoName => 'Prila Shakthi Auto';

  @override
  String get shakthiSwitchTitle => 'Prila Shakthi';

  @override
  String get shakthiSwitchOff =>
      'Any nearby pilot · switch on for women pilots only';

  @override
  String get shakthiTagline => 'Women pilots only · same fare';

  @override
  String get shakthiUnavailable => 'No Shakthi pilots online right now';

  @override
  String get shakthiDisclaimerBody =>
      'Shakthi rides are strictly for women passengers; pilots may cancel without penalty if a male rider boards alone.';

  @override
  String get shakthiDisclaimerConfirm => 'I understand, book Shakthi';

  @override
  String get shakthiDisclaimerCancel => 'Cancel';

  @override
  String get cancelReasonPilotMismatch => 'Pilot does not match photo / gender';

  @override
  String get cancelReasonPilotMismatchNote => '₹0 fee · Instant safety review';

  @override
  String get shaktiToggleTitle => 'Shakti • Female Captain Only';

  @override
  String get shaktiNoneNearby => 'No Shakti Captains online nearby right now.';

  @override
  String get noShaktiTitle => 'No Shakti Captains available right now';

  @override
  String get tryShaktiAgain => 'Try Shakti Again';

  @override
  String get bookAnyCaptain => 'Book any verified Captain';

  @override
  String get shaktiCaptainBadge => 'Shakti Captain';

  @override
  String get studentPerksTitle => 'Student Perks';

  @override
  String get studentNoneSub => 'Verify your College ID for exclusive offers';

  @override
  String get studentPendingPill => 'Under Review';

  @override
  String get studentPendingSub =>
      'Under Review • Usually verified within 24 hrs';

  @override
  String get studentVerifiedBadge => 'Verified Student';

  @override
  String studentValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get studentFailedPill => 'Verification Failed';

  @override
  String get studentExpiredPill => 'ID Expired';

  @override
  String get studentExpiredSub =>
      'Your Student ID has expired. Upload a current ID to keep student coupons.';

  @override
  String get studentReupload => 'Re-upload ID';

  @override
  String get studentScreenTitle => 'Student ID';

  @override
  String get studentGuidelinesTitle => 'Photo Guidelines for Fast Approval';

  @override
  String get studentRule1 =>
      'Upload both Front & Back of your valid College / University ID card.';

  @override
  String get studentRule2 =>
      'Clear, well-lit photo: place it flat on a table, no blur, glare, or cut-off corners.';

  @override
  String get studentRule3 =>
      'Details must be readable: your photo, name, college name, and validity/batch year.';

  @override
  String studentRule4(String name) {
    return 'Name match required: the name on your ID must match your Prila profile name ($name).';
  }

  @override
  String get studentCollegeLabel => 'College / Institute name';

  @override
  String get studentCollegeHint => 'e.g. Kakatiya Government College';

  @override
  String get studentFrontTitle => 'Front of ID Card';

  @override
  String get studentFrontCaption => 'Photo, Name & College Name';

  @override
  String get studentBackTitle => 'Back of ID Card';

  @override
  String get studentBackCaption => 'Validity Year, Roll No. & Address/Stamp';

  @override
  String get studentTakePhoto => 'Take Photo (Camera)';

  @override
  String get studentChooseGallery => 'Choose from Gallery';

  @override
  String get studentRetake => 'Retake';

  @override
  String get studentPreviewFullscreen => 'Preview Fullscreen';

  @override
  String get studentSubmit => 'Submit for Verification';

  @override
  String get studentUploading => 'Uploading…';

  @override
  String get studentSubmittedTitle => 'Under Review';

  @override
  String get studentSubmittedBody =>
      'We\'ve got your ID. It\'s usually verified within 24 hours and we\'ll notify you.';

  @override
  String get studentDone => 'Done';

  @override
  String get reconnecting => 'Reconnecting…';

  @override
  String get studentBadge => 'Student';

  @override
  String get dobLockedRow => 'Locked. Contact Support to change.';

  @override
  String slideToBook(String service) {
    return 'Slide to book $service';
  }

  @override
  String get slideToSendSos => 'Slide to send SOS';

  @override
  String get sosSheetTitle => 'Send an emergency alert?';

  @override
  String get sosSheetBody =>
      'We alert Prila support and your emergency contact with your live location.';

  @override
  String get tapToFlip => 'Tap to flip';

  @override
  String get welcomeAboard => 'You\'re all set';

  @override
  String get studentPromptTitle =>
      'College student? Unlock exclusive ride offers';

  @override
  String get studentPromptBody =>
      'Verify your College ID once and get student ride offers.';

  @override
  String get uploadCollegeId => 'Upload College ID';

  @override
  String get notNow => 'Not now';

  @override
  String get ridePinLabel => 'Ride PIN';

  @override
  String get ridePinCaption => 'Your personal ride PIN';

  @override
  String get rideOtpLabel => 'Ride OTP';

  @override
  String get perkFreeRidePill => '1 FREE RIDE · up to ₹40';

  @override
  String get perkRoutePickup => 'College Gate';

  @override
  String get perkRouteDrop => 'Town Center';

  @override
  String get perkRegularFare => '₹35';

  @override
  String get perkStudentFare => 'Student ₹25';

  @override
  String get perkVerifiedPill => 'Verified';

  @override
  String get perkSkipForNow => 'Skip for now';

  @override
  String get couponApplyRow => 'Apply coupon';

  @override
  String get couponSheetTitle => 'Apply coupon';

  @override
  String get couponEnterCode => 'Enter coupon code';

  @override
  String couponOffersAvailable(String n) {
    return '$n offers available';
  }

  @override
  String couponBestOffer(String amount, String code) {
    return 'Save $amount with $code';
  }

  @override
  String couponSave(String amount) {
    return 'Save $amount';
  }

  @override
  String couponPill(String code, String amount) {
    return '$code · -$amount';
  }

  @override
  String get couponRemove => 'Remove coupon';

  @override
  String get couponNoOffers => 'No coupons available for this trip right now';

  @override
  String couponClearedNote(String code, String reason) {
    return '$code was removed: $reason';
  }

  @override
  String get couponStackingHint => 'A discount is already applied to this fare';

  @override
  String couponMinFareTag(String amount) {
    return 'Min fare $amount';
  }

  @override
  String get couponShakthiTag => 'Prila Shakthi only';

  @override
  String get couponErrDisabled => 'Coupons are not available right now.';

  @override
  String get couponErrInvalid => 'This coupon code is not valid.';

  @override
  String get couponErrNotStarted => 'This coupon is not active yet.';

  @override
  String get couponErrExpired => 'This coupon has expired.';

  @override
  String get couponErrExhausted => 'This coupon has been fully claimed.';

  @override
  String get couponErrNotToday => 'This coupon is not valid today.';

  @override
  String get couponErrNotApplicable =>
      'This coupon is not valid for this trip.';

  @override
  String get couponErrMinFare =>
      'This fare is below the minimum for this coupon.';

  @override
  String get couponErrShakthiOnly =>
      'This coupon is for Prila Shakthi rides. Choose Prila Shakthi to use it.';

  @override
  String get couponErrStudentsOnly =>
      'This coupon is for verified students only.';

  @override
  String get couponErrAudience =>
      'This coupon isn\'t available for your account.';

  @override
  String get couponErrUserLimit => 'You have already used this coupon.';

  @override
  String get couponErrDailyLimit =>
      'You have reached today\'s limit for this coupon. Try again tomorrow.';

  @override
  String get couponErrStacking =>
      'A discount is already applied to this fare, so a coupon can\'t be added.';

  @override
  String get couponErrGeneric => 'That coupon didn\'t work. Try another one.';

  @override
  String get close => 'Close';

  @override
  String get refresh => 'Refresh';

  @override
  String get bookNow => 'Book now';

  @override
  String get couponDetails => 'Details';

  @override
  String get bookWithCoupon => 'Book with this coupon';

  @override
  String get couponsMultipleTitle => 'You have multiple coupons';

  @override
  String get couponWaitingTitle => 'You have a coupon waiting';

  @override
  String couponHeadline(String discount, String scope) {
    return '$discount off $scope';
  }

  @override
  String couponHeadlineAny(String discount) {
    return '$discount off your rides';
  }

  @override
  String couponScopeService(String service) {
    return '$service rides';
  }

  @override
  String get couponScopeShakthi => 'Prila Shakthi rides';

  @override
  String couponPercentOff(String value) {
    return '$value%';
  }

  @override
  String couponMetaLeft(String n) {
    return '$n left';
  }

  @override
  String couponMetaLeftToday(String n) {
    return '$n left today';
  }

  @override
  String couponMetaUpTo(String amount) {
    return 'Up to $amount off';
  }

  @override
  String couponUseBy(String date) {
    return 'Use by $date';
  }

  @override
  String couponEveryDay(String days) {
    return 'Every $days (IST)';
  }

  @override
  String couponWeekday(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'd0': 'Sunday',
      'd1': 'Monday',
      'd2': 'Tuesday',
      'd3': 'Wednesday',
      'd4': 'Thursday',
      'd5': 'Friday',
      'd6': 'Saturday',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get couponStudentsOnly => 'Verified students only';

  @override
  String get couponNewUsersOnly => 'New riders only';

  @override
  String get couponTermMinFare => 'Minimum fare';

  @override
  String get couponTermMaxDiscount => 'Maximum discount';

  @override
  String get couponTermServices => 'Valid on';

  @override
  String get couponTermCities => 'Valid in';

  @override
  String get couponTermPayment => 'Payment';

  @override
  String get couponTermUses => 'Your uses left';

  @override
  String get couponTermValidity => 'Validity';

  @override
  String get couponTermFor => 'For';

  @override
  String get couponAllServices => 'All services';

  @override
  String get couponAllCities => 'All cities';

  @override
  String get couponAnyPayment => 'Cash or UPI';

  @override
  String get couponNoMinFare => 'No minimum';

  @override
  String get couponNoLimit => 'No limit';

  @override
  String get couponNoEnd => 'No end date';

  @override
  String get couponAllRiders => 'All riders';

  @override
  String get couponTapToCopy => 'Tap to copy';

  @override
  String couponAutoPill(String code, String amount) {
    return '$code · Auto-applied (-$amount)';
  }

  @override
  String get couponChange => 'Change';

  @override
  String couponTicketGet(String offer) {
    return 'Get $offer';
  }

  @override
  String get couponTicketDetails => 'Coupon details';

  @override
  String get couponsAutoNote =>
      'Best eligible coupon auto-applies when you book';

  @override
  String couponsAvailable(int count) {
    return 'Available coupons ($count)';
  }

  @override
  String couponValidTill(String date) {
    return 'Valid till $date';
  }

  @override
  String get couponsTermsNote => 'All terms & conditions apply';

  @override
  String couponOff(String amount) {
    return '$amount off';
  }

  @override
  String couponAppliedAuto(String code, String amount) {
    return '$code · Auto-applied · Saving $amount';
  }

  @override
  String couponAppliedManual(String code, String amount) {
    return '$code · Saving $amount';
  }

  @override
  String get couponRemoveShort => 'Remove';
}
