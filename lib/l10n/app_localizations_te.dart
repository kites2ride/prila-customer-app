// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get appName => 'Prila';

  @override
  String hello(String name) {
    return 'నమస్కారం, $name';
  }

  @override
  String get continueCta => 'కొనసాగించండి';

  @override
  String get phoneLoginTitle => 'మీ ఫోన్ నంబర్ ఇవ్వండి';

  @override
  String get phoneLoginSubtitle => 'మేము ఒక OTP పంపుతాము';

  @override
  String get phoneHint => '10 అంకెల మొబైల్ నంబర్';

  @override
  String get sendOtp => 'OTP పంపండి';

  @override
  String get otpTitle => 'OTP నమోదు చేయండి';

  @override
  String otpSubtitle(String phone) {
    return '$phone కు కోడ్ పంపబడింది';
  }

  @override
  String get verifyOtp => 'నిర్ధారించండి';

  @override
  String get permissionsTitle => 'లొకేషన్ & నోటిఫికేషన్లు అనుమతించండి';

  @override
  String get permissionsBody =>
      'సమీప పైలట్లను కనుగొనడానికి మరియు ట్రిప్ అప్‌డేట్ల కోసం Prila కి లొకేషన్ అవసరం.';

  @override
  String get allowPermissions => 'అనుమతించండి';

  @override
  String get skipForNow => 'ఇప్పుడు కాదు';

  @override
  String get maintenanceTitle => 'త్వరలో తిరిగి వస్తాము';

  @override
  String get updateRequiredTitle => 'అప్‌డేట్ అవసరం';

  @override
  String get updateOptionalTitle => 'అప్‌డేట్ అందుబాటులో ఉంది';

  @override
  String get updateNow => 'ఇప్పుడు అప్‌డేట్ చేయండి';

  @override
  String get later => 'తర్వాత';

  @override
  String get homeTitle => 'హోమ్';

  @override
  String get myRides => 'నా రైడ్స్';

  @override
  String get wallet => 'వాలెట్';

  @override
  String get account => 'అకౌంట్';

  @override
  String get darkMode => 'డార్క్ మోడ్';

  @override
  String get language => 'భాష';

  @override
  String get logOut => 'లాగ్ అవుట్';

  @override
  String get retry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get errorGeneric => 'ఏదో తప్పు జరిగింది';

  @override
  String get emptyGeneric => 'ఇంకా ఏమీ లేదు';

  @override
  String get bikeRide => 'బైక్ రైడ్';

  @override
  String get autoRide => 'ఆటో రైడ్';

  @override
  String get parcelLogistics => 'పార్సెల్ / లాజిస్టిక్స్';

  @override
  String get findRide => 'రైడ్ కనుగొనండి';

  @override
  String get profileSetupTitle => 'మీ ప్రొఫైల్ సెటప్ చేయండి';

  @override
  String get nameHint => 'మీ పేరు';

  @override
  String get save => 'సేవ్';

  @override
  String get notifications => 'నోటిఫికేషన్లు';

  @override
  String get support => 'సపోర్ట్';

  @override
  String versionLabel(String version) {
    return 'వెర్షన్ $version';
  }

  @override
  String get pickup => 'పికప్';

  @override
  String get drop => 'డ్రాప్';

  @override
  String get pickupHint => 'పికప్ స్థలం';

  @override
  String get dropHint => 'ఎక్కడికి?';

  @override
  String get couponCode => 'కూపన్ కోడ్';

  @override
  String get prilaShakti => 'Prila Shakti';

  @override
  String get prilaShaktiHint => 'మహిళా పైలట్లతో మాత్రమే మ్యాచ్';

  @override
  String get fareEstimate => 'ఛార్జీ అంచనా';

  @override
  String get discount => 'డిస్కౌంట్';

  @override
  String get cashOnly => 'పైలట్‌కు క్యాష్ చెల్లించండి';

  @override
  String get getEstimate => 'అంచనా తీసుకోండి';

  @override
  String get refreshEstimate => 'అంచనా రిఫ్రెష్';

  @override
  String get yourRide => 'మీ రైడ్';

  @override
  String get statusSearching => 'పైలట్ వెతుకుతున్నాం…';

  @override
  String get statusPilotComing => 'పైలట్ వస్తున్నారు';

  @override
  String get statusPilotArrived => 'పైలట్ వచ్చారు';

  @override
  String get statusInProgress => 'ట్రిప్ నడుస్తోంది';

  @override
  String get statusCompleted => 'ట్రిప్ పూర్తి';

  @override
  String get statusNoPilot => 'సమీపంలో పైలట్లు లేరు';

  @override
  String get statusCancelled => 'రద్దు';

  @override
  String get findingYourPilot => 'మీ పైలట్‌ను వెతుకుతున్నాం';

  @override
  String get searchStatusContacting => 'సమీప పైలట్లను సంప్రదిస్తున్నాం…';

  @override
  String get searchStatusClosest =>
      'మీకు అత్యంత దగ్గరలో ఉన్నవారిని చూస్తున్నాం…';

  @override
  String get searchStatusAlmost => 'దాదాపు అయిపోయింది…';

  @override
  String get estimatedFare => 'అంచనా ఛార్జీ';

  @override
  String get searchingPilots => 'సమీప పైలట్లను వెతుకుతున్నాం';

  @override
  String get shareOtp => 'ప్రారంభించడానికి ఈ OTP ని పైలట్‌తో పంచుకోండి';

  @override
  String get fare => 'ఛార్జీ';

  @override
  String get rateRide => 'రైడ్ రేట్ చేయండి';

  @override
  String get cancelRide => 'రైడ్ రద్దు';

  @override
  String get backHome => 'హోమ్‌కు తిరిగి';

  @override
  String get howWasRide => 'మీ రైడ్ ఎలా ఉంది?';

  @override
  String get submitRating => 'రేటింగ్ సమర్పించండి';

  @override
  String get noRidesYet => 'ఇంకా రైడ్స్ లేవు — మొదటి ట్రిప్ బుక్ చేయండి';

  @override
  String get activeRideBanner => 'యాక్టివ్ రైడ్';

  @override
  String get couponsOn => 'కూపన్లు అందుబాటులో';

  @override
  String get studentCoupon => 'స్టూడెంట్ ఆఫర్';

  @override
  String get notificationsTitle => 'నోటిఫికేషన్లు';

  @override
  String get noNotifications => 'ఇంకా నోటిఫికేషన్లు లేవు';

  @override
  String get shareTrip => 'ట్రిప్ షేర్ చేయండి';

  @override
  String get shareTripCopied => 'షేర్ లింక్ సిద్ధం';

  @override
  String get sos => 'SOS';

  @override
  String get sosSent => 'సహాయ హెచ్చరిక పంపబడింది';

  @override
  String get notHereYetTitle => 'మేము ఇంకా ఇక్కడ లేము';

  @override
  String get notHereYetAction => 'వేరే స్థలం ప్రయత్నించండి';

  @override
  String get whereTo => 'ఎక్కడికి వెళ్లాలి?';

  @override
  String get searchPickupHint => 'పికప్ స్థలం';

  @override
  String get searchDropHint => 'మీరు ఎక్కడికి వెళ్తున్నారు?';

  @override
  String get currentLocation => 'ప్రస్తుత స్థలం';

  @override
  String get useCurrentLocation => 'ప్రస్తుత స్థలాన్ని వాడండి';

  @override
  String get setOnMap => 'మ్యాప్‌లో స్థలం ఎంచుకోండి';

  @override
  String get setOnMapShort => 'మ్యాప్‌లో ఎంచుకోండి';

  @override
  String get savedHome => 'ఇల్లు';

  @override
  String get savedWork => 'ఆఫీసు';

  @override
  String get saveAsHome => 'ఇల్లుగా సేవ్ చేయండి';

  @override
  String get saveAsWork => 'ఆఫీసుగా సేవ్ చేయండి';

  @override
  String get savedPlaceDone => 'సేవ్ అయింది';

  @override
  String get recentPlaces => 'ఇటీవలి స్థలాలు';

  @override
  String get noPlacesFound =>
      'స్థలాలు దొరకలేదు. వేరే పేరు ప్రయత్నించండి లేదా మ్యాప్‌లో ఎంచుకోండి.';

  @override
  String get searchUnavailable =>
      'ఇప్పుడు వెతకడం పని చేయడం లేదు. మ్యాప్‌లో స్థలం ఎంచుకోవచ్చు.';

  @override
  String get noInternet => 'ఇంటర్నెట్ కనెక్షన్ లేదు';

  @override
  String get locationOffTitle => 'మీ ఫోన్ లొకేషన్ ఆఫ్‌లో ఉంది';

  @override
  String get turnOnLocation => 'ఆన్ చేయండి';

  @override
  String get allowLocation => 'అనుమతించండి';

  @override
  String get openSettings => 'సెట్టింగ్స్';

  @override
  String get locationNeeded =>
      'మీరు ఉన్న చోటు నుండే పికప్ చేయడానికి లొకేషన్ అనుమతించండి.';

  @override
  String get swapPlaces => 'పికప్, డ్రాప్ మార్చండి';

  @override
  String get poweredByGoogle => 'Powered by Google';

  @override
  String get setPickupTitle => 'మీ పికప్ స్థలం ఎంచుకోండి';

  @override
  String get setDropTitle => 'మీ డ్రాప్ స్థలం ఎంచుకోండి';

  @override
  String get confirmPickup => 'పికప్ నిర్ధారించండి';

  @override
  String get confirmDrop => 'డ్రాప్ నిర్ధారించండి';

  @override
  String get pinnedLocation => 'ఎంచుకున్న స్థలం';

  @override
  String get findingAddress => 'చిరునామా వెతుకుతోంది…';

  @override
  String get addressUnavailable =>
      'చిరునామా దొరకలేదు. పిన్‌ను కొంచెం కదిలించి మళ్లీ ప్రయత్నించండి.';

  @override
  String get myLocation => 'నా స్థలం';

  @override
  String bookService(String service) {
    return '$service బుక్ చేయండి';
  }

  @override
  String tripSummary(String km, String min) {
    return '$km కి.మీ · $min నిమి';
  }

  @override
  String get cash => 'నగదు';

  @override
  String get apply => 'వర్తింపజేయండి';

  @override
  String get recenter => 'పైలట్‌ను చూపించు';

  @override
  String pilotEtaMin(String min) {
    return '$min నిమిషాల్లో వస్తున్నారు';
  }

  @override
  String get mapLoadFailed =>
      'మ్యాప్ లోడ్ కాలేదు. ఇంటర్నెట్ చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get pilotCancelledFinding =>
      'మీ పైలట్ రద్దు చేశారు. మీకు మరో పైలట్‌ను వెతుకుతున్నాం…';

  @override
  String get yourPilot => 'మీ పైలట్';

  @override
  String get whoPays => 'ఎవరు చెల్లిస్తారు?';

  @override
  String get payAtPickup => 'పికప్ వద్ద చెల్లింపు';

  @override
  String get payAtPickupHint => 'పంపేవారు పికప్ వద్ద పైలట్‌కు చెల్లిస్తారు';

  @override
  String get payAtDrop => 'డ్రాప్ వద్ద చెల్లింపు';

  @override
  String get payAtDropHint => 'అందుకునేవారు డ్రాప్ వద్ద పైలట్‌కు చెల్లిస్తారు';

  @override
  String payAtPickupLine(String amount) {
    return 'పికప్ వద్ద పైలట్‌కు $amount చెల్లించండి';
  }

  @override
  String payAtDropLine(String amount) {
    return 'అందుకునేవారు డ్రాప్ వద్ద పైలట్‌కు $amount చెల్లిస్తారు';
  }

  @override
  String get vehicleBike => 'బైక్';

  @override
  String get vehicleAuto => 'ఆటో';

  @override
  String get vehicleParcel => 'పార్సెల్';

  @override
  String get vehicleLogistics => 'లాజిస్టిక్స్';

  @override
  String get fareNight => 'రాత్రి ఛార్జీ';

  @override
  String get fareRushHour => 'రద్దీ సమయం';

  @override
  String get fareHighDemand => 'ఎక్కువ డిమాండ్';

  @override
  String get fareTraffic => 'భారీ ట్రాఫిక్';

  @override
  String fareTimesNormal(String x) {
    return 'సాధారణ ఛార్జీకి $x రెట్లు';
  }

  @override
  String get acctSecApp => 'యాప్';

  @override
  String get acctSoon => 'త్వరలో';

  @override
  String get acctSoonTitle => 'త్వరలో వస్తుంది';

  @override
  String get acctSoonBody =>
      'మీ కోసం దీనిని సిద్ధం చేస్తున్నాము. సిద్ధమైన వెంటనే ఇక్కడ కనిపిస్తుంది.';

  @override
  String get nowLabel => 'ఇప్పుడు';

  @override
  String get serviceSubtitleBike => 'ట్రాఫిక్‌ను తప్పించుకోండి';

  @override
  String get serviceSubtitleAuto => 'త్వరిత ప్రయాణం';

  @override
  String get serviceSubtitleParcel => 'పార్సెల్స్ పంపండి';

  @override
  String get serviceSubtitleLogistics => 'మినీ ట్రక్కులు';

  @override
  String get filterAll => 'అన్నీ';

  @override
  String get filterCompleted => 'పూర్తయినవి';

  @override
  String get filterCancelled => 'రద్దయినవి';

  @override
  String get rebook => 'మళ్లీ బుక్ చేయండి';

  @override
  String get dateToday => 'ఈరోజు';

  @override
  String get dateYesterday => 'నిన్న';

  @override
  String get pillPaid => 'చెల్లించారు';

  @override
  String get pillCompleted => 'పూర్తయింది';

  @override
  String get pillNoPilot => 'పైలట్ లేరు';

  @override
  String get savedPlaces => 'సేవ్ చేసిన స్థలాలు';

  @override
  String get noSavedPlaces =>
      'ఇంకా స్థలాలు సేవ్ చేయలేదు. వెతికేటప్పుడు ఇల్లు లేదా పని స్థలాన్ని సేవ్ చేయండి.';

  @override
  String get sosHint => 'అత్యవసర కాంటాక్ట్‌లు & లైవ్ షేర్';

  @override
  String get pickupFrom => 'ఇక్కడి నుండి పికప్';

  @override
  String get ridesTab => 'యాక్టివిటీ';

  @override
  String get badgeFastest => 'వేగవంతం';

  @override
  String get addPlace => 'స్థలం జోడించండి';

  @override
  String get hintSearchHome => 'ఇల్లు వెతకండి...';

  @override
  String get hintSearchWork => 'పని స్థలం వెతకండి...';

  @override
  String get hintRailway => 'రైల్వే స్టేషన్...';

  @override
  String get hintBusStand => 'బస్ స్టాండ్...';

  @override
  String get prilaCredits => 'ప్రిలా క్రెడిట్స్';

  @override
  String get creditsHint => 'రిఫరల్స్, క్యాష్‌బ్యాక్ ఆటోమేటిక్‌గా వర్తిస్తుంది';

  @override
  String get paymentMethods => 'చెల్లింపు పద్ధతులు';

  @override
  String get upiScanPay => 'UPI స్కాన్ & పే';

  @override
  String get upiScanPayHint => 'ఏదైనా UPI యాప్‌తో పైలట్‌కు చెల్లించండి';

  @override
  String get cashHint => 'రైడ్ తర్వాత నేరుగా చెల్లించండి';

  @override
  String get creditsHistoryLink => 'చరిత్ర';

  @override
  String get walletDefault => 'డిఫాల్ట్';

  @override
  String get couponsSub => 'మీ రైడ్ల కోసం ఆఫర్లు & డిస్కౌంట్లు';

  @override
  String get addCouponSub => 'రైడ్ డిస్కౌంట్ కోసం కూపన్ నమోదు చేయండి';

  @override
  String get couponsReferrals => 'కూపన్లు & రిఫరల్స్';

  @override
  String get coupons => 'కూపన్లు';

  @override
  String get addCouponCode => 'కూపన్ కోడ్ జోడించండి';

  @override
  String get addReferralCode => 'రిఫరల్ కోడ్ జోడించండి';

  @override
  String get referralHint => 'స్నేహితుడి నుండి ఆహ్వాన కోడ్ వచ్చిందా?';

  @override
  String get promoInputHint => 'కోడ్ నమోదు చేయండి, ఉదా. PRILA15';

  @override
  String get referralInputHint => 'ఆహ్వాన కోడ్ నమోదు చేయండి';

  @override
  String get applyCode => 'కోడ్ వర్తింపజేయండి';

  @override
  String get noCouponsNow => 'ఇప్పుడు కూపన్లు అందుబాటులో లేవు';

  @override
  String get promoSaved => 'కోడ్ సేవ్ అయింది. బుక్ చేసినప్పుడు వర్తిస్తుంది.';

  @override
  String get promoNotAvailable => 'కూపన్లు ఇంకా అందుబాటులో లేవు.';

  @override
  String get referralApplied => 'రిఫరల్ కోడ్ జోడించబడింది.';

  @override
  String get referralNotAvailable => 'రిఫరల్ కోడ్‌లు ఇంకా అందుబాటులో లేవు.';

  @override
  String get codeInvalid => 'ఆ కోడ్ పని చేయలేదు. సరిచూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get helpTitle => 'సహాయం';

  @override
  String get safetySos => 'భద్రత & SOS';

  @override
  String get inviteFriendsTitle => 'స్నేహితులను ప్రిలాకు ఆహ్వానించండి';

  @override
  String inviteFriendsSub(String amount) {
    return 'వారు మొదటి రైడ్ తీసుకుంటే ₹$amount ప్రిలా క్రెడిట్స్ పొందండి';
  }

  @override
  String get shareCode => 'కోడ్ షేర్ చేయండి →';

  @override
  String get referEarnTitle => 'రిఫర్ & సంపాదించండి';

  @override
  String get yourReferralCode => 'మీ రిఫరల్ కోడ్';

  @override
  String get copyCode => 'కాపీ';

  @override
  String get codeCopied => 'కోడ్ కాపీ అయింది';

  @override
  String get shareWhatsApp => 'వాట్సాప్‌లో షేర్ చేయండి';

  @override
  String get referralSoon => 'మీ ఆహ్వాన కోడ్ త్వరలో ఇక్కడ కనిపిస్తుంది.';

  @override
  String get couponsAutoSub =>
      'మీకు ఎక్కువ ఆదా చేసేదాన్ని మేము ఆటోమేటిక్‌గా వర్తింపజేస్తాము';

  @override
  String get appAndMore => 'యాప్ & మరిన్ని';

  @override
  String get earnTitle => 'డ్రైవింగ్ లేదా డెలివరీతో సంపాదించండి';

  @override
  String get earnSub => 'ప్రిలా పైలట్‌గా చేరండి';

  @override
  String get languageTitle => 'భాషను ఎంచుకోండి';

  @override
  String get langEnglish => 'English';

  @override
  String get langTelugu => 'తెలుగు';

  @override
  String get riderDefaultName => 'రైడర్';

  @override
  String get creditHistoryEmpty => 'ఇంకా క్రెడిట్ కార్యకలాపం లేదు.';

  @override
  String get inviteFriendsSubGeneric =>
      'స్నేహితులతో ప్రిలాను షేర్ చేసి ప్రిలా క్రెడిట్స్ సంపాదించండి';

  @override
  String inviteShareText(String code) {
    return 'నాతో ప్రిలాలో చేరండి! సైన్ అప్ చేసేటప్పుడు నా కోడ్ $code వాడండి.';
  }

  @override
  String get profileTitle => 'ప్రొఫైల్';

  @override
  String get profileName => 'పేరు';

  @override
  String get profilePhone => 'ఫోన్ నంబర్';

  @override
  String get profileEmail => 'ఇమెయిల్';

  @override
  String get profileGender => 'లింగం';

  @override
  String get profileDob => 'పుట్టిన తేదీ';

  @override
  String get profileMemberSince => 'సభ్యత్వం ప్రారంభం';

  @override
  String get profileEmergency => 'అత్యవసర కాంటాక్ట్';

  @override
  String get addGender => 'లింగం జోడించండి';

  @override
  String get addEmail => 'ఇమెయిల్ జోడించండి';

  @override
  String get fieldRequired => 'అవసరం';

  @override
  String get add => 'జోడించండి';

  @override
  String get edit => 'సవరించండి';

  @override
  String get genderMale => 'పురుషుడు';

  @override
  String get genderFemale => 'స్త్రీ';

  @override
  String get genderOther => 'ఇతరులు';

  @override
  String get profileNameHint => 'పూర్తి పేరు';

  @override
  String get nameInvalid => 'మీ పేరు నమోదు చేయండి (2–60 అక్షరాలు)';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get emailInvalid => 'సరైన ఇమెయిల్ చిరునామా నమోదు చేయండి';

  @override
  String get editName => 'పేరు సవరించండి';

  @override
  String get editEmail => 'ఇమెయిల్ సవరించండి';

  @override
  String get selectGender => 'లింగం ఎంచుకోండి';

  @override
  String get selectDob => 'పుట్టిన తేదీ';

  @override
  String get emergencyContactName => 'కాంటాక్ట్ పేరు';

  @override
  String get emergencyContactPhone => '10 అంకెల మొబైల్ నంబర్';

  @override
  String get emergencyHint =>
      'మీరు SOS నొక్కినప్పుడు ఈ వ్యక్తికి మీ లైవ్ ట్రిప్ షేర్ చేయబడుతుంది.';

  @override
  String get emergencyPhoneInvalid => 'సరైన 10 అంకెల మొబైల్ నంబర్ నమోదు చేయండి';

  @override
  String get profileSaved => 'సేవ్ అయింది';

  @override
  String get notSet => 'సెట్ చేయలేదు';

  @override
  String get helpUnavailable => 'సపోర్ట్ ప్రస్తుతం అందుబాటులో లేదు';

  @override
  String get tripDetails => 'ట్రిప్ వివరాలు';

  @override
  String tripWith(String service, String driver) {
    return '$driverతో $service';
  }

  @override
  String get receipt => 'రసీదు';

  @override
  String get invoice => 'ఇన్‌వాయిస్';

  @override
  String get invoiceSoon => 'ఇన్‌వాయిస్‌లు ఇంకా అందుబాటులో లేవు';

  @override
  String get fareBreakdown => 'ఛార్జీ వివరాలు';

  @override
  String get baseFare => 'బేస్ ఛార్జీ';

  @override
  String get distanceFare => 'దూరం';

  @override
  String get timeFare => 'సమయం';

  @override
  String get waitingFare => 'వెయిటింగ్';

  @override
  String get promoDiscount => 'ప్రోమో తగ్గింపు';

  @override
  String get platformFee => 'ప్లాట్‌ఫామ్ ఫీజు';

  @override
  String get totalPaid => 'చెల్లించిన మొత్తం';

  @override
  String get paymentMethodLabel => 'చెల్లింపు పద్ధతి';

  @override
  String get payUpi => 'UPI';

  @override
  String get noTip => 'టిప్ ఇవ్వలేదు';

  @override
  String get addTip => 'టిప్ ఇవ్వండి';

  @override
  String get tipSoon => 'టిప్ సదుపాయం త్వరలో వస్తుంది';

  @override
  String get noRating => 'రేటింగ్ లేదు';

  @override
  String ratedStars(int n) {
    return '$n ★ రేటింగ్ ఇచ్చారు';
  }

  @override
  String get getHelpRide => 'ఈ రైడ్ గురించి సహాయం పొందండి';

  @override
  String get getHelpRideSub =>
      'సమస్య, పోయిన వస్తువు లేదా ఛార్జీ ప్రశ్న తెలపండి';

  @override
  String get tripLoadFailed => 'ఈ ట్రిప్‌ను లోడ్ చేయలేకపోయాం';

  @override
  String get mapUnavailable => 'ఈ ట్రిప్‌కు మ్యాప్ అందుబాటులో లేదు';

  @override
  String get settingsTitle => 'సెట్టింగ్స్';

  @override
  String get settingsSubtitle => 'ప్రొఫైల్, ఇష్టమైనవి, డార్క్ మోడ్ & లాగౌట్';

  @override
  String get settingsGeneral => 'సాధారణ';

  @override
  String get settingsOthers => 'ఇతరాలు';

  @override
  String get favourites => 'ఇష్టమైనవి';

  @override
  String get manageFavourites => 'ఇష్టమైన ప్రదేశాలను నిర్వహించండి';

  @override
  String get about => 'గురించి';

  @override
  String get logout => 'లాగౌట్';

  @override
  String get cancel => 'రద్దు';

  @override
  String get logoutConfirmTitle => 'లాగౌట్ చేయాలా?';

  @override
  String get logoutConfirmBody =>
      'మీరు మీ ఫోన్ నంబర్‌తో మళ్లీ సైన్ ఇన్ చేయాలి.';

  @override
  String get deleteAccount => 'ఖాతాను తొలగించండి';

  @override
  String get deleteAccountTitle => 'మీ ఖాతాను తొలగించాలా?';

  @override
  String get deleteAccountBody =>
      'ఇది మీ ఖాతా, రైడ్ చరిత్ర మరియు సేవ్ చేసిన ప్రదేశాలను శాశ్వతంగా తొలగిస్తుంది. దీన్ని వెనక్కి తీసుకోలేరు. మా సపోర్ట్ బృందం ధృవీకరించి తొలగింపును పూర్తి చేస్తుంది.';

  @override
  String get deleteAccountContinue => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get addressRetry =>
      'ఈ ప్రదేశానికి చిరునామా దొరకలేదు. పిన్‌ను కొంచెం కదిలించి మళ్లీ ప్రయత్నించండి.';

  @override
  String get phoneWhatsYourNumber => 'మీ నంబర్ ఏమిటి?';

  @override
  String get phoneEnterHint => '10 అంకెల నంబర్ నమోదు చేయండి';

  @override
  String get next => 'తదుపరి';

  @override
  String get consentPrefix =>
      'కొనసాగడం ద్వారా, మీకు 18 సంవత్సరాలు నిండాయని నిర్ధారిస్తూ, ఈ నిబంధనలకు అంగీకరిస్తున్నారు: ';

  @override
  String get consentAnd => ' మరియు ';

  @override
  String get termsLabel => 'నిబంధనలు & షరతులు';

  @override
  String get privacyLabel => 'గోప్యతా విధానం';

  @override
  String get legalUnavailable => 'ఈ పేజీ ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String tripMinDrop(String min, String time) {
    return '$min నిమి · డ్రాప్ $time';
  }

  @override
  String get addStop => 'స్టాప్ జోడించండి';

  @override
  String get addStopSoon => 'బహుళ స్టాప్‌లు త్వరలో వస్తాయి';

  @override
  String get offers => 'ఆఫర్లు';

  @override
  String get offersTitle => 'ఆఫర్లు & ప్రోమో కోడ్‌లు';

  @override
  String get noOffers => 'ప్రస్తుతం ఆఫర్లు లేవు';

  @override
  String get removeOffer => 'ఆఫర్ తొలగించు';

  @override
  String seatsCount(int n) {
    return '$n సీట్లు';
  }

  @override
  String payCashAmount(String amount) {
    return '$amount నగదు చెల్లించండి';
  }

  @override
  String payUpiAmount(String amount) {
    return '$amount UPI ద్వారా చెల్లించండి';
  }

  @override
  String paidAmount(String amount) {
    return '$amount చెల్లించారు';
  }

  @override
  String promoCovered(String amount) {
    return 'మీ ప్రోమోతో ప్రిలా $amount భరించింది';
  }

  @override
  String get youPayLabel => 'మీరు చెల్లించేది';

  @override
  String get doneAction => 'పూర్తయింది';

  @override
  String get searchAgain => 'మళ్ళీ వెతకండి';

  @override
  String get noPilotsBody =>
      'ప్రస్తుతం దగ్గరలోని పైలట్లందరూ బిజీగా ఉన్నారు. కొంత సేపటి తర్వాత మళ్ళీ ప్రయత్నించండి.';

  @override
  String get ratingWhatWentWell => 'ఏమి బాగుంది?';

  @override
  String get ratingWhatWentWrong => 'ఏమి బాగోలేదు?';

  @override
  String get ratingTagPolite => 'మర్యాదగా';

  @override
  String get ratingTagSafe => 'సురక్షిత డ్రైవింగ్';

  @override
  String get ratingTagOnTime => 'సమయానికి';

  @override
  String get ratingTagClean => 'శుభ్రమైన వాహనం';

  @override
  String get ratingTagKnewRoute => 'దారి తెలుసు';

  @override
  String get ratingTagRude => 'అమర్యాదగా';

  @override
  String get ratingTagUnsafe => 'ప్రమాదకర డ్రైవింగ్';

  @override
  String get ratingTagExtraMoney => 'ఎక్కువ డబ్బు అడిగారు';

  @override
  String get ratingTagLate => 'ఆలస్యం';

  @override
  String get ratingTagDirty => 'అపరిశుభ్రమైన వాహనం';

  @override
  String get ratingTagWrongRoute => 'తప్పు దారి';

  @override
  String get boostTitle => 'పైలట్ త్వరగా దొరకాలంటే ఛార్జీ పెంచండి';

  @override
  String get boostHint => 'ఆ అదనపు మొత్తం నేరుగా మీ పైలట్‌కు వెళ్తుంది.';

  @override
  String boostChip(String amount) {
    return '+$amount';
  }

  @override
  String get fareBoost => 'ఛార్జీ పెంపు';

  @override
  String get cancelRequestTitle => 'రైడ్ అభ్యర్థనను రద్దు చేయాలా?';

  @override
  String get cancelRequestSubtitle => 'రద్దు రుసుము ఏదీ వసూలు చేయబడదు.';

  @override
  String get keepSearching => 'వెతుకుతూ ఉండండి';

  @override
  String get yesCancelRequest => 'అవును, అభ్యర్థన రద్దు చేయండి';

  @override
  String get cancelWhyTitle => 'ఎందుకు రద్దు చేయాలనుకుంటున్నారు?';

  @override
  String get cancelFreePill => 'ఉచిత రద్దు';

  @override
  String cancelFeePill(String fee) {
    return '₹$fee రద్దు రుసుము వర్తిస్తుంది';
  }

  @override
  String get cancelReasonLongWait => 'తక్కువ నిరీక్షణ సమయం ఆశించాను';

  @override
  String get cancelReasonNotMoving => 'కెప్టెన్ పికప్ వైపు రావడం లేదు';

  @override
  String get cancelReasonAskedCancel => 'కెప్టెన్ రద్దు చేయమన్నారు';

  @override
  String get cancelReasonExtraMoney =>
      'కెప్టెన్ అదనపు డబ్బు / నగదు మాత్రమే అడిగారు';

  @override
  String get cancelReasonUnreachable => 'కెప్టెన్‌ను సంప్రదించలేకపోయాను';

  @override
  String get cancelReasonWrongLocation =>
      'పికప్ లేదా డ్రాప్ లొకేషన్ తప్పుగా ఇచ్చాను';

  @override
  String get cancelReasonPlanChanged => 'ప్లాన్ మారింది / రైడ్ అవసరం లేదు';

  @override
  String get cancelReasonOther => 'ఇతర';

  @override
  String get cancelOtherHint => 'ఏమి జరిగిందో చెప్పండి (ఐచ్ఛికం)';

  @override
  String get nudgeWrongLocation =>
      'పికప్ లేదా డ్రాప్ తప్పా? రద్దు చేయకుండానే సరిచేయవచ్చు.';

  @override
  String get editPickupDrop => 'పికప్ / డ్రాప్ మార్చండి';

  @override
  String get nudgeUnreachable =>
      'రద్దు చేసే ముందు మరోసారి కెప్టెన్‌కు కాల్ చేయండి.';

  @override
  String get callCaptain => 'కెప్టెన్‌కు కాల్';

  @override
  String get nudgeFindAnother =>
      'ఈ కెప్టెన్‌ను వదిలి వెంటనే మీకు కొత్త కెప్టెన్‌ను వెతుకుతాం.';

  @override
  String get keepMyRide => 'నా రైడ్ ఉంచండి';

  @override
  String get findAnotherCaptain => 'మరో కెప్టెన్‌ను వెతకండి';

  @override
  String get yesCancelRide => 'అవును, రైడ్ రద్దు చేయండి';

  @override
  String get rideCancelledSnack => 'రైడ్ రద్దయింది';

  @override
  String get locationPromptTitle => 'లొకేషన్ ఆన్ చేయండి';

  @override
  String get locationPromptBody =>
      'మీ పికప్ పాయింట్ సెట్ చేయడానికి మరియు మీ దగ్గరి కెప్టెన్లను చూపడానికి Prilaకి మీ లొకేషన్ అవసరం.';

  @override
  String get noThanks => 'వద్దు, ధన్యవాదాలు';

  @override
  String get locationGpsOffBanner =>
      'లొకేషన్ ఆఫ్‌లో ఉంది · ఖచ్చితమైన పికప్ కోసం ఆన్ చేయడానికి నొక్కండి';

  @override
  String get locationPermissionBanner =>
      'లొకేషన్ అనుమతి ఆఫ్‌లో ఉంది · అనుమతించడానికి నొక్కండి';

  @override
  String get locationOffBanner =>
      'లొకేషన్ ఆఫ్‌లో ఉంది • ఆన్ చేయడానికి నొక్కండి';

  @override
  String get findingLocation => 'మీ లొకేషన్ వెతుకుతోంది...';

  @override
  String get setPickupLocation => 'పికప్ లొకేషన్ సెట్ చేయండి';

  @override
  String get comingSoonBadge => 'త్వరలో వస్తోంది';

  @override
  String get comingSoonDefaultMessage => 'మీ ప్రాంతంలో త్వరలో ప్రారంభం!';

  @override
  String get gotIt => 'సరే';

  @override
  String get servicesUnavailable =>
      'మీ ప్రాంతంలో ప్రస్తుతం సేవలు అందుబాటులో లేవు. కాసేపట్లో మళ్లీ చూడండి.';

  @override
  String get notifPreferences => 'నోటిఫికేషన్ ప్రాధాన్యతలు';

  @override
  String get notifRideUpdates => 'రైడ్ అప్‌డేట్లు';

  @override
  String get notifAlwaysOn => 'ఎల్లప్పుడూ ఆన్';

  @override
  String get notifOffersPromos => 'ఆఫర్లు & ప్రమోషన్లు';

  @override
  String get markAllRead => 'అన్నీ చదివినట్లు గుర్తించు';

  @override
  String get filterRides => 'రైడ్లు';

  @override
  String get filterOffers => 'ఆఫర్లు';

  @override
  String get groupToday => 'ఈరోజు';

  @override
  String get groupEarlier => 'ఇంతకు ముందు';

  @override
  String get justNow => 'ఇప్పుడే';

  @override
  String get profileChangeNumber => 'నంబర్ మార్చాలా? లాగ్ అవుట్';

  @override
  String get profileSetupSubtitle => 'కొన్ని వివరాలు ఇవ్వండి, రైడ్‌కు సిద్ధం.';

  @override
  String get fullNameLabel => 'పూర్తి పేరు';

  @override
  String get genderShaktiHelper =>
      'మహిళా రైడర్లకు శక్తి అందుబాటులో ఉంటుంది — మహిళా కెప్టెన్లతో మాత్రమే ప్రయాణం.';

  @override
  String get dobPlaceholder => 'DD / MM / YYYY';

  @override
  String dobUnderage(String min) {
    return 'Prila వాడటానికి మీకు $min ఏళ్లు నిండాలి';
  }

  @override
  String get studentUnlocked => 'విద్యార్థి కూపన్లు అన్‌లాక్ అయ్యాయి!';

  @override
  String get shakthiBikeName => 'ప్రిలా శక్తి బైక్';

  @override
  String get shakthiAutoName => 'ప్రిలా శక్తి ఆటో';

  @override
  String get shakthiSwitchTitle => 'ప్రిలా శక్తి';

  @override
  String get shakthiSwitchOff =>
      'దగ్గరలోని ఏ పైలట్ అయినా · మహిళా పైలట్ల కోసం ఆన్ చేయండి';

  @override
  String get shakthiTagline => 'మహిళా పైలట్లు మాత్రమే · అదే ఛార్జీ';

  @override
  String get shakthiUnavailable => 'ప్రస్తుతం శక్తి పైలట్లు ఆన్‌లైన్‌లో లేరు';

  @override
  String get shakthiDisclaimerBody =>
      'శక్తి రైడ్‌లు మహిళా ప్రయాణికుల కోసం మాత్రమే; ఒక పురుషుడు ఒంటరిగా ఎక్కితే పైలట్లు జరిమానా లేకుండా రద్దు చేయవచ్చు.';

  @override
  String get shakthiDisclaimerConfirm => 'అర్థమైంది, శక్తి బుక్ చేయండి';

  @override
  String get shakthiDisclaimerCancel => 'రద్దు';

  @override
  String get cancelReasonPilotMismatch => 'పైలట్ ఫోటో / లింగంతో సరిపోలడం లేదు';

  @override
  String get cancelReasonPilotMismatchNote => '₹0 ఛార్జీ · తక్షణ భద్రతా సమీక్ష';

  @override
  String get shaktiToggleTitle => 'శక్తి • మహిళా కెప్టెన్ మాత్రమే';

  @override
  String get shaktiNoneNearby =>
      'ప్రస్తుతం సమీపంలో శక్తి కెప్టెన్లు ఆన్‌లైన్‌లో లేరు.';

  @override
  String get noShaktiTitle => 'ప్రస్తుతం శక్తి కెప్టెన్లు అందుబాటులో లేరు';

  @override
  String get tryShaktiAgain => 'శక్తి మళ్లీ ప్రయత్నించండి';

  @override
  String get bookAnyCaptain => 'ఏ వెరిఫైడ్ కెప్టెన్‌నైనా బుక్ చేయండి';

  @override
  String get shaktiCaptainBadge => 'శక్తి కెప్టెన్';

  @override
  String get studentPerksTitle => 'విద్యార్థి ప్రయోజనాలు';

  @override
  String get studentNoneSub =>
      'ప్రత్యేక ఆఫర్ల కోసం మీ కాలేజీ IDని ధృవీకరించండి';

  @override
  String get studentPendingPill => 'సమీక్షలో ఉంది';

  @override
  String get studentPendingSub =>
      'సమీక్షలో ఉంది • సాధారణంగా 24 గంటల్లో ధృవీకరిస్తాం';

  @override
  String get studentVerifiedBadge => 'ధృవీకరించిన విద్యార్థి';

  @override
  String studentValidUntil(String date) {
    return '$date వరకు చెల్లుతుంది';
  }

  @override
  String get studentFailedPill => 'ధృవీకరణ విఫలమైంది';

  @override
  String get studentExpiredPill => 'ID గడువు ముగిసింది';

  @override
  String get studentExpiredSub =>
      'మీ విద్యార్థి ID గడువు ముగిసింది. కూపన్ల కోసం కొత్త IDని అప్‌లోడ్ చేయండి.';

  @override
  String get studentReupload => 'IDని మళ్లీ అప్‌లోడ్ చేయండి';

  @override
  String get studentScreenTitle => 'విద్యార్థి ID';

  @override
  String get studentGuidelinesTitle => 'త్వరిత ఆమోదం కోసం ఫోటో సూచనలు';

  @override
  String get studentRule1 =>
      'మీ కాలేజీ / యూనివర్సిటీ ID కార్డు ముందు మరియు వెనుక రెండూ అప్‌లోడ్ చేయండి.';

  @override
  String get studentRule2 =>
      'స్పష్టమైన, వెలుతురు ఉన్న ఫోటో: బల్లపై చదునుగా ఉంచండి, బ్లర్ లేదా మెరుపు లేకుండా.';

  @override
  String get studentRule3 =>
      'వివరాలు చదవగలిగేలా ఉండాలి: ఫోటో, పేరు, కాలేజీ పేరు, చెల్లుబాటు/బ్యాచ్ సంవత్సరం.';

  @override
  String studentRule4(String name) {
    return 'పేరు సరిపోలాలి: IDలోని పేరు మీ Prila ప్రొఫైల్ పేరుతో ($name) సరిపోవాలి.';
  }

  @override
  String get studentCollegeLabel => 'కాలేజీ / సంస్థ పేరు';

  @override
  String get studentCollegeHint => 'ఉదా. కాకతీయ ప్రభుత్వ కళాశాల';

  @override
  String get studentFrontTitle => 'ID కార్డు ముందు వైపు';

  @override
  String get studentFrontCaption => 'ఫోటో, పేరు & కాలేజీ పేరు';

  @override
  String get studentBackTitle => 'ID కార్డు వెనుక వైపు';

  @override
  String get studentBackCaption =>
      'చెల్లుబాటు సంవత్సరం, రోల్ నంబర్ & చిరునామా/స్టాంప్';

  @override
  String get studentTakePhoto => 'ఫోటో తీయండి (కెమెరా)';

  @override
  String get studentChooseGallery => 'గ్యాలరీ నుండి ఎంచుకోండి';

  @override
  String get studentRetake => 'మళ్లీ తీయండి';

  @override
  String get studentPreviewFullscreen => 'పూర్తి స్క్రీన్‌లో చూడండి';

  @override
  String get studentSubmit => 'ధృవీకరణ కోసం సమర్పించండి';

  @override
  String get studentUploading => 'అప్‌లోడ్ అవుతోంది…';

  @override
  String get studentSubmittedTitle => 'సమీక్షలో ఉంది';

  @override
  String get studentSubmittedBody =>
      'మీ ID అందింది. సాధారణంగా 24 గంటల్లో ధృవీకరిస్తాం, మేము మీకు తెలియజేస్తాం.';

  @override
  String get studentDone => 'పూర్తయింది';

  @override
  String get reconnecting => 'మళ్లీ కనెక్ట్ అవుతోంది…';

  @override
  String get studentBadge => 'విద్యార్థి';

  @override
  String get dobLockedRow =>
      'లాక్ చేయబడింది. మార్చడానికి సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String slideToBook(String service) {
    return '$service బుక్ చేయడానికి స్లైడ్ చేయండి';
  }

  @override
  String get slideToSendSos => 'SOS పంపడానికి స్లైడ్ చేయండి';

  @override
  String get sosSheetTitle => 'అత్యవసర అలర్ట్ పంపాలా?';

  @override
  String get sosSheetBody =>
      'మీ లైవ్ లొకేషన్‌తో Prila సపోర్ట్‌కు మరియు మీ అత్యవసర కాంటాక్ట్‌కు అలర్ట్ పంపుతాము.';

  @override
  String get tapToFlip => 'తిప్పడానికి నొక్కండి';

  @override
  String get welcomeAboard => 'అన్నీ సిద్ధం';

  @override
  String get studentPromptTitle =>
      'కాలేజీ విద్యార్థా? ప్రత్యేక రైడ్ ఆఫర్లు పొందండి';

  @override
  String get studentPromptBody =>
      'మీ కాలేజీ IDని ఒక్కసారి ధృవీకరించి విద్యార్థి రైడ్ ఆఫర్లు పొందండి.';

  @override
  String get uploadCollegeId => 'కాలేజీ ID అప్‌లోడ్ చేయండి';

  @override
  String get notNow => 'ఇప్పుడు వద్దు';

  @override
  String get ridePinLabel => 'రైడ్ PIN';

  @override
  String get ridePinCaption => 'మీ వ్యక్తిగత రైడ్ PIN';

  @override
  String get rideOtpLabel => 'రైడ్ OTP';

  @override
  String get perkFreeRidePill => '1 ఉచిత రైడ్ · ₹40 వరకు';

  @override
  String get perkRoutePickup => 'కాలేజ్ గేట్';

  @override
  String get perkRouteDrop => 'టౌన్ సెంటర్';

  @override
  String get perkRegularFare => '₹35';

  @override
  String get perkStudentFare => 'విద్యార్థి ₹25';

  @override
  String get perkVerifiedPill => 'ధృవీకరించబడింది';

  @override
  String get perkSkipForNow => 'ప్రస్తుతానికి స్కిప్ చేయండి';

  @override
  String get couponApplyRow => 'కూపన్ వర్తింపజేయండి';

  @override
  String get couponSheetTitle => 'కూపన్ వర్తింపజేయండి';

  @override
  String get couponEnterCode => 'కూపన్ కోడ్ నమోదు చేయండి';

  @override
  String couponOffersAvailable(String n) {
    return '$n ఆఫర్లు అందుబాటులో ఉన్నాయి';
  }

  @override
  String couponBestOffer(String amount, String code) {
    return '$codeతో $amount ఆదా చేయండి';
  }

  @override
  String couponSave(String amount) {
    return '$amount ఆదా';
  }

  @override
  String couponPill(String code, String amount) {
    return '$code · -$amount';
  }

  @override
  String get couponRemove => 'కూపన్ తొలగించు';

  @override
  String get couponNoOffers => 'ఈ ట్రిప్‌కు ప్రస్తుతం కూపన్లు లేవు';

  @override
  String couponClearedNote(String code, String reason) {
    return '$code తొలగించబడింది: $reason';
  }

  @override
  String get couponStackingHint => 'ఈ ఛార్జీకి ఇప్పటికే డిస్కౌంట్ వర్తించింది';

  @override
  String couponMinFareTag(String amount) {
    return 'కనీస ఛార్జీ $amount';
  }

  @override
  String get couponShakthiTag => 'ప్రిలా శక్తి మాత్రమే';

  @override
  String get couponErrDisabled => 'కూపన్లు ప్రస్తుతం అందుబాటులో లేవు.';

  @override
  String get couponErrInvalid => 'ఈ కూపన్ కోడ్ చెల్లదు.';

  @override
  String get couponErrNotStarted => 'ఈ కూపన్ ఇంకా ప్రారంభం కాలేదు.';

  @override
  String get couponErrExpired => 'ఈ కూపన్ గడువు ముగిసింది.';

  @override
  String get couponErrExhausted => 'ఈ కూపన్ పూర్తిగా వినియోగించబడింది.';

  @override
  String get couponErrNotToday => 'ఈ కూపన్ ఈ రోజు చెల్లదు.';

  @override
  String get couponErrNotApplicable => 'ఈ కూపన్ ఈ ట్రిప్‌కు వర్తించదు.';

  @override
  String get couponErrMinFare =>
      'ఈ కూపన్‌కు ఛార్జీ కనీస మొత్తం కంటే తక్కువగా ఉంది.';

  @override
  String get couponErrShakthiOnly =>
      'ఈ కూపన్ ప్రిలా శక్తి రైడ్‌లకు మాత్రమే. ప్రిలా శక్తిని ఎంచుకోండి.';

  @override
  String get couponErrStudentsOnly =>
      'ఈ కూపన్ ధృవీకరించబడిన విద్యార్థులకు మాత్రమే.';

  @override
  String get couponErrAudience => 'ఈ కూపన్ మీ ఖాతాకు అందుబాటులో లేదు.';

  @override
  String get couponErrUserLimit => 'మీరు ఈ కూపన్‌ను ఇప్పటికే ఉపయోగించారు.';

  @override
  String get couponErrDailyLimit =>
      'ఈ కూపన్ ఈ రోజు పరిమితి చేరుకుంది. రేపు మళ్లీ ప్రయత్నించండి.';

  @override
  String get couponErrStacking =>
      'ఈ ఛార్జీకి ఇప్పటికే డిస్కౌంట్ వర్తించింది, కాబట్టి కూపన్ జోడించలేరు.';

  @override
  String get couponErrGeneric => 'ఆ కూపన్ పని చేయలేదు. మరొకటి ప్రయత్నించండి.';

  @override
  String get close => 'మూసివేయి';

  @override
  String get refresh => 'రిఫ్రెష్';

  @override
  String get bookNow => 'ఇప్పుడే బుక్ చేయండి';

  @override
  String get couponDetails => 'వివరాలు';

  @override
  String get bookWithCoupon => 'ఈ కూపన్‌తో బుక్ చేయండి';

  @override
  String get couponsMultipleTitle => 'మీ వద్ద అనేక కూపన్లు ఉన్నాయి';

  @override
  String get couponWaitingTitle => 'మీ కోసం ఒక కూపన్ సిద్ధంగా ఉంది';

  @override
  String couponHeadline(String discount, String scope) {
    return '$scopeపై $discount తగ్గింపు';
  }

  @override
  String couponHeadlineAny(String discount) {
    return 'మీ రైడ్లపై $discount తగ్గింపు';
  }

  @override
  String couponScopeService(String service) {
    return '$service రైడ్లు';
  }

  @override
  String get couponScopeShakthi => 'ప్రిలా శక్తి రైడ్లు';

  @override
  String couponPercentOff(String value) {
    return '$value%';
  }

  @override
  String couponMetaLeft(String n) {
    return '$n మిగిలి ఉన్నాయి';
  }

  @override
  String couponMetaLeftToday(String n) {
    return 'ఈ రోజు $n మిగిలి ఉన్నాయి';
  }

  @override
  String couponMetaUpTo(String amount) {
    return 'గరిష్టంగా $amount తగ్గింపు';
  }

  @override
  String couponUseBy(String date) {
    return '$date లోపు వాడండి';
  }

  @override
  String couponEveryDay(String days) {
    return 'ప్రతి $days (IST)';
  }

  @override
  String couponWeekday(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'd0': 'ఆదివారం',
      'd1': 'సోమవారం',
      'd2': 'మంగళవారం',
      'd3': 'బుధవారం',
      'd4': 'గురువారం',
      'd5': 'శుక్రవారం',
      'd6': 'శనివారం',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get couponStudentsOnly => 'ధృవీకరించబడిన విద్యార్థులకు మాత్రమే';

  @override
  String get couponNewUsersOnly => 'కొత్త రైడర్లకు మాత్రమే';

  @override
  String get couponTermMinFare => 'కనీస ఛార్జీ';

  @override
  String get couponTermMaxDiscount => 'గరిష్ట తగ్గింపు';

  @override
  String get couponTermServices => 'వర్తించే సేవలు';

  @override
  String get couponTermCities => 'వర్తించే నగరాలు';

  @override
  String get couponTermPayment => 'చెల్లింపు';

  @override
  String get couponTermUses => 'మీకు మిగిలిన వినియోగాలు';

  @override
  String get couponTermValidity => 'చెల్లుబాటు';

  @override
  String get couponTermFor => 'ఎవరికి';

  @override
  String get couponAllServices => 'అన్ని సేవలు';

  @override
  String get couponAllCities => 'అన్ని నగరాలు';

  @override
  String get couponAnyPayment => 'నగదు లేదా UPI';

  @override
  String get couponNoMinFare => 'కనీసం లేదు';

  @override
  String get couponNoLimit => 'పరిమితి లేదు';

  @override
  String get couponNoEnd => 'ముగింపు తేదీ లేదు';

  @override
  String get couponAllRiders => 'అందరు రైడర్లకు';

  @override
  String get couponTapToCopy => 'కాపీ చేయడానికి నొక్కండి';

  @override
  String couponAutoPill(String code, String amount) {
    return '$code · ఆటోమేటిక్‌గా వర్తించింది (-$amount)';
  }

  @override
  String get couponChange => 'మార్చండి';

  @override
  String couponTicketGet(String offer) {
    return '$offer పొందండి';
  }

  @override
  String get couponTicketDetails => 'కూపన్ వివరాలు';

  @override
  String get couponsAutoNote =>
      'మీరు బుక్ చేసినప్పుడు అత్యుత్తమ అర్హత గల కూపన్ ఆటోమేటిక్‌గా వర్తిస్తుంది';

  @override
  String couponsAvailable(int count) {
    return 'అందుబాటులో ఉన్న కూపన్లు ($count)';
  }

  @override
  String couponValidTill(String date) {
    return '$date వరకు చెల్లుతుంది';
  }

  @override
  String get couponsTermsNote => 'అన్ని నిబంధనలు వర్తిస్తాయి';

  @override
  String couponOff(String amount) {
    return '$amount తగ్గింపు';
  }

  @override
  String couponAppliedAuto(String code, String amount) {
    return '$code · ఆటోమేటిక్‌గా వర్తించింది · $amount ఆదా';
  }

  @override
  String couponAppliedManual(String code, String amount) {
    return '$code · $amount ఆదా';
  }

  @override
  String get couponRemoveShort => 'తొలగించు';
}
