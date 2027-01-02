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
  String get otpTitle => 'ఈ నంబర్‌కు పంపిన కోడ్‌ను నమోదు చేయండి';

  @override
  String otpSubtitle(String phone) {
    return '$phone కు కోడ్ పంపబడింది';
  }

  @override
  String get verifyOtp => 'నిర్ధారించండి';

  @override
  String otpResendIn(String time) {
    return '$time లో కోడ్ మళ్లీ పంపండి';
  }

  @override
  String get otpResend => 'కోడ్ మళ్లీ పంపండి';

  @override
  String get otpResent => 'కొత్త కోడ్ పంపబడింది';

  @override
  String get otpChangeNumber => 'మార్చండి';

  @override
  String get otpRateLimited =>
      'చాలా ఎక్కువ OTP అభ్యర్థనలు. దయచేసి కొద్దిసేపు వేచి ఉండి మళ్లీ ప్రయత్నించండి.';

  @override
  String get otpSendFailed =>
      'OTP పంపడం సాధ్యపడలేదు. దయచేసి కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get otpCooldown =>
      'మరో OTP అడిగే ముందు దయచేసి కొన్ని సెకన్లు వేచి ఉండండి.';

  @override
  String get otpExpired => 'ఈ OTP గడువు ముగిసింది. దయచేసి కొత్తది అడగండి.';

  @override
  String get otpInvalid => 'ఆ OTP సరిపోలేదు. దయచేసి చూసి మళ్లీ ప్రయత్నించండి.';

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
  String get maintenanceBody =>
      'దయచేసి కొద్దిసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get updateRequiredTitle => 'అప్‌డేట్ అవసరం';

  @override
  String get updateOptionalTitle => 'అప్‌డేట్ అందుబాటులో ఉంది';

  @override
  String get updateNow => 'ఇప్పుడు అప్‌డేట్ చేయండి';

  @override
  String get updateStoreUnavailable =>
      'స్టోర్‌ను తెరవడం సాధ్యం కాలేదు. దయచేసి మీ యాప్ స్టోర్ నుండి Prila ను అప్‌డేట్ చేయండి.';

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
  String get prilaShakti => 'Prila Shakthi';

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
  String get cancelledByYou => 'మీరు ఈ రైడ్‌ను రద్దు చేశారు';

  @override
  String get cancelledByPilot => 'మీ పైలట్ ఈ రైడ్‌ను రద్దు చేశారు';

  @override
  String get cancelledByPrila => 'Prila ఈ రైడ్‌ను రద్దు చేసింది';

  @override
  String cancelledReasonLine(String reason) {
    return 'కారణం: $reason';
  }

  @override
  String cancelledFeeCharged(String amount) {
    return 'రద్దు రుసుము: $amount';
  }

  @override
  String get cancelledNoFee => 'రద్దు రుసుము వసూలు చేయలేదు';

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
  String get shareOtp => 'ఈ OTP ని పైలట్‌కు చెప్పండి';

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
  String get ratingThanks => 'రేటింగ్ ఇచ్చినందుకు ధన్యవాదాలు!';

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
  String get addHome => 'ఇల్లు జోడించండి';

  @override
  String get addWork => 'ఆఫీసు జోడించండి';

  @override
  String get recentPlaces => 'ఇటీవలి స్థలాలు';

  @override
  String get noPlacesFound =>
      'సరిపోలే స్థలాలు దొరకలేదు — చిన్న ల్యాండ్‌మార్క్ ప్రయత్నించండి లేదా మ్యాప్‌లో సెట్ చేయండి';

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
  String get rebook => 'మళ్లీ బుక్';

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
  String get creditsHintNoBalance =>
      'రైడర్ రిఫరల్ రివార్డులు కింద రైడ్ కూపన్లుగా కనిపిస్తాయి';

  @override
  String couponsActiveBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count యాక్టివ్',
      one: '1 యాక్టివ్',
    );
    return '$_temp0';
  }

  @override
  String couponReadyBanner(String title) {
    return '$title వాడటానికి సిద్ధం';
  }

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
  String waitFreeCountdown(String time, String rate) {
    return 'పైలట్ వేచి ఉన్నారు · ఉచిత వేచి ఉండే సమయం $timeలో ముగుస్తుంది (తర్వాత నిమిషానికి ₹$rate)';
  }

  @override
  String waitChargeActive(String time, String rate) {
    return 'వేచి ఉండే ఛార్జీ అమలులో ఉంది · $time (నిమిషానికి ₹$rate ఛార్జీకి జతవుతుంది)';
  }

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
  String get settingsSubtitle => 'ప్రొఫైల్, సేవ్ చేసిన ప్రదేశాలు & లాగౌట్';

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
  String get earlierCancelFee => 'మునుపటి రద్దు రుసుము';

  @override
  String cancelDuesAdded(String fee) {
    return '+ మునుపటి రైడ్ రద్దు రుసుము $fee';
  }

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
  String get chatWithCaptain => 'కెప్టెన్‌తో చాట్';

  @override
  String get chatMessageHint => 'సందేశం టైప్ చేయండి';

  @override
  String get chatSend => 'పంపండి';

  @override
  String get chatEmpty =>
      'ఇంకా సందేశాలు లేవు. త్వరిత జవాబును నొక్కండి లేదా సందేశం టైప్ చేయండి.';

  @override
  String get chatClosed => 'ఈ రైడ్‌కు చాట్ మూసివేయబడింది.';

  @override
  String get chatUnavailable => 'ప్రస్తుతం చాట్ అందుబాటులో లేదు.';

  @override
  String get chatQuickRepliesLabel => 'త్వరిత జవాబులు';

  @override
  String get chatQuickWhereAreYou => 'మీరు ఎక్కడ ఉన్నారు?';

  @override
  String get chatQuickAtPickup => 'నేను పికప్ పాయింట్ వద్ద ఉన్నాను';

  @override
  String get chatQuickComingNow => 'ఇప్పుడే వస్తున్నాను';

  @override
  String get chatQuickWait2 => 'దయచేసి 2 నిమిషాలు ఆగండి';

  @override
  String get chatQuickCallMe => 'నాకు కాల్ చేయండి';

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
  String get ridePinRefresh => 'PIN రిఫ్రెష్ చేయండి';

  @override
  String get ridePinRefreshTitle => 'మీ రైడ్ PIN ను రిఫ్రెష్ చేయాలా?';

  @override
  String get ridePinRefreshBody =>
      'పాత PIN వెంటనే పనిచేయదు. కొత్త PIN ను మీ పైలట్‌కు చెప్పండి.';

  @override
  String get ridePinUpdated => 'రైడ్ PIN అప్డేట్ అయింది';

  @override
  String get ridePinRefreshFailed =>
      'రైడ్ PIN ను అప్డేట్ చేయలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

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
  String get paymentMethodUnavailable =>
      'ఆ చెల్లింపు విధానం ప్రస్తుతం అందుబాటులో లేదు. దయచేసి నగదు ఎంచుకోండి.';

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

  @override
  String get haveReferralCode => 'రిఫరల్ కోడ్ ఉందా?';

  @override
  String get referralFieldHint => 'మీ స్నేహితుడి రిఫరల్ కోడ్ నమోదు చేయండి';

  @override
  String get referralFieldClear => 'రిఫరల్ కోడ్ తొలగించండి';

  @override
  String get referralErrInvalid =>
      'ఆ రిఫరల్ కోడ్ చెల్లదు. సరిచూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get referralErrSelf => 'మీ సొంత రిఫరల్ కోడ్‌ను ఉపయోగించలేరు.';

  @override
  String get referralErrAlreadyOnboarded =>
      'రిఫరల్ కోడ్‌లను కొత్త రైడర్లు మాత్రమే జోడించగలరు.';

  @override
  String get referralErrAlreadyReferred =>
      'మీరు ఇప్పటికే రిఫరల్ కోడ్‌ను ఉపయోగించారు.';

  @override
  String get referralErrDisabled =>
      'రిఫరల్స్ ప్రస్తుతం నిలిపివేయబడ్డాయి. త్వరలో మళ్లీ చూడండి!';

  @override
  String get referralProgramBreak =>
      'రిఫరల్ ప్రోగ్రామ్ ప్రస్తుతం విరామంలో ఉంది. త్వరలో మళ్లీ చూడండి!';

  @override
  String referredWithCode(String code) {
    return '$code కోడ్‌తో రిఫర్ అయ్యారు';
  }

  @override
  String get referralErrGeneric =>
      'ఈ రిఫరల్ కోడ్‌ను జోడించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String referEarnSub(String amount) {
    return 'స్నేహితులను ఆహ్వానించండి, మీ ఇద్దరికీ ₹$amount రైడ్ కూపన్ లభిస్తుంది';
  }

  @override
  String get referEarnSubGeneric =>
      'స్నేహితులను ఆహ్వానించండి, మీ ఇద్దరికీ రైడ్ కూపన్ వస్తుంది';

  @override
  String referralExplain(int requiredTrips, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      requiredTrips,
      locale: localeName,
      other: '$requiredTrips రైడ్‌లు',
      one: '1 రైడ్',
    );
    return 'స్నేహితులను ప్రిలాకు ఆహ్వానించండి. వారు $_temp0 పూర్తి చేసినప్పుడు, మీ ఇద్దరికీ ₹$amount రైడ్ కూపన్ లభిస్తుంది.';
  }

  @override
  String get referralLoadError => 'రిఫరల్ వివరాలను లోడ్ చేయలేకపోయాం.';

  @override
  String get referralRetry => 'మళ్లీ ప్రయత్నించు';

  @override
  String get referralCopyCode => 'కోడ్ కాపీ చేయి';

  @override
  String get referralShare => 'వాట్సాప్ ద్వారా షేర్ చేయి';

  @override
  String get referralShareCopied =>
      'వాట్సాప్ తెరవలేకపోయాం. బదులుగా సందేశం కాపీ అయింది.';

  @override
  String get referralInvited => 'ఆహ్వానించినవారు';

  @override
  String get referralRewardsEarned => 'పొందిన రివార్డ్‌లు';

  @override
  String get referralFriendsTitle => 'మీ ఆహ్వానాలు';

  @override
  String get referralNoInvites =>
      'ఇంకా ఆహ్వానాలు లేవు. మీ కోడ్‌ను షేర్ చేసి ప్రారంభించండి.';

  @override
  String get referralFriendDefault => 'స్నేహితుడు';

  @override
  String referralProgress(int done, int total) {
    return '$done / $total రైడ్‌లు';
  }

  @override
  String get referralStatusPending => 'కొనసాగుతోంది';

  @override
  String get referralStatusQualified => 'అర్హత పొందారు';

  @override
  String get referralStatusCredited => 'రివార్డ్ అందింది';

  @override
  String get referralStatusRejected => 'అర్హత లేదు';

  @override
  String get adSponsored => 'ప్రాయోజిత';

  @override
  String get adDismiss => 'ప్రకటనను మూసివేయి';

  @override
  String get settingsHelpButton => 'సహాయం';

  @override
  String get settingsDeleteAccountTitle => 'మీ ఖాతాను తొలగించాలా?';

  @override
  String get settingsDeleteAccountBody =>
      'మీ ఖాతా వెంటనే మూసివేయబడుతుంది, సేవ్ చేసిన స్థలాలు తొలగించబడతాయి. దీన్ని మీరే వెనక్కి తీసుకోలేరు: ఖాతాను తిరిగి పొందాలంటే మా సపోర్ట్ బృందానికి ఇమెయిల్ చేయాలి, మరియు పునరుద్ధరణ ఒక్కసారి మాత్రమే సాధ్యం.';

  @override
  String get settingsDeleteAccountAction => 'తొలగించు';

  @override
  String get deleteAccountActiveRide =>
      'మీకు రైడ్ కొనసాగుతోంది. ఖాతాను తొలగించే ముందు దాన్ని పూర్తి చేయండి లేదా రద్దు చేయండి.';

  @override
  String get logoutBlockedActiveRide =>
      'మీకు రైడ్ కొనసాగుతోంది. లాగౌట్ చేసే ముందు దాన్ని పూర్తి చేయండి లేదా రద్దు చేయండి.';

  @override
  String get logoutCheckFailed =>
      'మీకు రైడ్ కొనసాగుతోందో లేదో చూడలేకపోయాం. మీ ఇంటర్నెట్ కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get gateBackToRide => 'మీ రైడ్‌కు తిరిగి వెళ్లండి';

  @override
  String get deleteAccountFailed =>
      'ఖాతాను తొలగించలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get aboutPrilaTitle => 'Prila గురించి';

  @override
  String get aboutPrivacyPolicy => 'గోప్యతా విధానం';

  @override
  String get aboutTermsOfUse => 'వినియోగ నిబంధనలు';

  @override
  String get aboutLicenses => 'ఓపెన్-సోర్స్ లైసెన్స్‌లు';

  @override
  String get aboutLinkUnavailable => 'ఈ లింక్ ప్రస్తుతం అందుబాటులో లేదు.';

  @override
  String get faqsTitle => 'తరచుగా అడిగే ప్రశ్నలు';

  @override
  String get faqsTopics => 'అంశాలు';

  @override
  String get ticketsButton => 'టికెట్లు';

  @override
  String get faqHelpful => 'ఇది ఉపయోగపడిందా?';

  @override
  String get faqYes => 'అవును';

  @override
  String get faqNo => 'కాదు';

  @override
  String get faqThanks => 'మీ అభిప్రాయానికి ధన్యవాదాలు';

  @override
  String get raiseTicket => 'టికెట్ పెట్టండి';

  @override
  String get helplineCall => 'కాల్';

  @override
  String get helplineWhatsApp => 'వాట్సాప్';

  @override
  String get myConversationsTitle => 'నా సంభాషణలు';

  @override
  String get ticketsEmptyTitle => 'చూపించడానికి టికెట్లు లేవు';

  @override
  String get ticketsEmptyBody =>
      'మీరు భవిష్యత్తులో పెట్టే టికెట్లు ఇక్కడ కనిపిస్తాయి';

  @override
  String get ticketsLoadError => 'మీ టికెట్లను లోడ్ చేయలేకపోయాం.';

  @override
  String get ticketStatusOpen => 'తెరిచి ఉంది';

  @override
  String get ticketStatusResolved => 'పరిష్కరించబడింది';

  @override
  String get ticketReplyLabel => 'Prila సపోర్ట్ సమాధానం';

  @override
  String get ticketCategoryOther => 'ఇతర';

  @override
  String get ticketCategoryLabel => 'వర్గం';

  @override
  String get ticketSubjectLabel => 'విషయం';

  @override
  String get ticketDescriptionLabel => 'మీ సమస్యను వివరించండి';

  @override
  String get ticketSubmit => 'సమర్పించు';

  @override
  String get ticketRaised => 'టికెట్ నమోదైంది. మేము త్వరలో సంప్రదిస్తాం.';

  @override
  String get ticketRaiseFailed =>
      'మీ టికెట్‌ను నమోదు చేయలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get ticketFieldRequired => 'ఈ ఫీల్డ్ తప్పనిసరి';

  @override
  String get faqTopicRides => 'రైడ్లు & ఛార్జీలు';

  @override
  String get faqTopicAccount => 'ఖాతా & యాప్';

  @override
  String get faqTopicReferrals => 'రిఫరల్స్ & కూపన్లు';

  @override
  String get faqTopicSafety => 'భద్రత & అత్యవసరం';

  @override
  String get faqRides1Q => 'నా ఛార్జీ ఎలా నిర్ణయించబడుతుంది?';

  @override
  String get faqRides1A =>
      'మీ మార్గానికి ఛార్జీని Prila సర్వర్లు లెక్కిస్తాయి.\nఇది దూరం, సమయం, డిమాండ్ మరియు ట్రాఫిక్‌పై ఆధారపడి ఉంటుంది.\nరైడ్ నిర్ధారించే ముందే ఛార్జీ కనిపిస్తుంది.';

  @override
  String get faqRides2Q => 'రైడ్‌ను ఎలా రద్దు చేయాలి?';

  @override
  String get faqRides2A =>
      'రైడ్ తెరిచి రద్దు చేయి నొక్కండి.\nకారణాన్ని ఎంచుకుని నిర్ధారించండి.\nపైలట్ దగ్గరకు వచ్చాక రద్దు చేస్తే రుసుము ఉండవచ్చు.';

  @override
  String get faqRides3Q => 'పైలట్ దొరకకపోతే ఏమిటి?';

  @override
  String get faqRides3A =>
      'కొద్దిసేపు వెతుకుతూనే ఉంటాం.\nఎవరూ అంగీకరించకపోతే ఛార్జీ లేకుండా రైడ్ ముగుస్తుంది.\nమళ్లీ ప్రయత్నించవచ్చు లేదా పికప్ స్థలాన్ని మార్చవచ్చు.';

  @override
  String get faqAccount1Q => 'నా ప్రొఫైల్‌ను ఎలా మార్చాలి?';

  @override
  String get faqAccount1A =>
      'ఖాతా, తర్వాత సెట్టింగ్స్, తర్వాత ప్రొఫైల్‌కు వెళ్లండి.\nమీ పేరు, వివరాలను మార్చి సేవ్ చేయండి.\nపుట్టిన తేదీని సపోర్ట్ ద్వారా మాత్రమే మార్చగలం.';

  @override
  String get faqAccount2Q => 'భాష లేదా థీమ్‌ను ఎలా మార్చాలి?';

  @override
  String get faqAccount2A =>
      'ఖాతా ట్యాబ్ తెరవండి.\nయాప్ & మరిన్ని కింద భాష లేదా డార్క్ మోడ్ ఎంచుకోండి.\nమీ ఎంపిక గుర్తుంచుకోబడుతుంది.';

  @override
  String get faqAccount3Q => 'నా ఖాతాను ఎలా తొలగించాలి?';

  @override
  String get faqAccount3A =>
      'సెట్టింగ్స్‌కు వెళ్లి ఖాతా తొలగించు నొక్కండి.\nతొలగింపు శాశ్వతం, వెనక్కి తీసుకోలేరు.\nరైడ్ కొనసాగుతున్నప్పుడు తొలగించలేరు.';

  @override
  String get faqReferrals1Q => 'రిఫర్ & ఎర్న్ ఎలా పనిచేస్తుంది?';

  @override
  String get faqReferrals1A =>
      'మీ రిఫరల్ కోడ్‌ను స్నేహితులతో పంచుకోండి.\nవారు సైన్ అప్ చేసేటప్పుడు దాన్ని నమోదు చేస్తారు.\nవారి మొదటి రైడ్ తర్వాత మీ ఇద్దరికీ రివార్డ్ వస్తుంది.';

  @override
  String get faqReferrals2Q => 'కూపన్‌ను ఎలా వాడాలి?';

  @override
  String get faqReferrals2A =>
      'వాలెట్ తెరిచి ప్రమోషన్స్ నొక్కండి.\nనచ్చిన కోడ్‌పై అప్లై నొక్కండి.\nబుక్ చేసే ముందే ఛార్జీలో డిస్కౌంట్ కనిపిస్తుంది.';

  @override
  String get faqReferrals3Q => 'నా కూపన్ ఎందుకు వర్తించలేదు?';

  @override
  String get faqReferrals3A =>
      'కోడ్ గడువు ముగిసి ఉండవచ్చు లేదా పరిమితి చేరి ఉండవచ్చు.\nకొన్ని కోడ్‌లు కొన్ని సేవలకు లేదా మొదటి రైడ్‌కు మాత్రమే పనిచేస్తాయి.\nకోడ్ నిబంధనలు చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get faqSafety1Q => 'అత్యవసరంలో ఏమి చేయాలి?';

  @override
  String get faqSafety1A =>
      'రైడ్ సమయంలో SOS బటన్ ఉపయోగించండి.\nఇది మీ లైవ్ లొకేషన్‌తో Prila సేఫ్టీకి అలర్ట్ పంపి, అత్యవసర సేవలకు కాల్ చేయడానికి వీలు కల్పిస్తుంది.\nమీరు ప్రమాదంలో ఉంటే వెంటనే మీ స్థానిక అత్యవసర నంబర్‌కు కాల్ చేయండి.';

  @override
  String get faqSafety2Q => 'నా పైలట్‌ను ఎలా ధృవీకరించుకోవాలి?';

  @override
  String get faqSafety2A =>
      'యాప్‌లో పైలట్ పేరు, ఫోటో, వాహన నంబర్ చూడండి.\nవివరాలు సరిపోయాకే రైడ్ OTP చెప్పండి.\nతేడా ఉంటే టికెట్ ద్వారా తెలియజేయండి.';

  @override
  String get faqSafety3Q => 'నేను వాహనంలో వస్తువు మర్చిపోయాను.';

  @override
  String get faqSafety3A =>
      'పైలట్ వివరాల కోసం నా రైడ్స్‌లో ట్రిప్ తెరవండి.\nహెల్ప్‌లైన్‌కు కాల్ చేయండి, పైలట్‌ను సంప్రదించడంలో సహాయం చేస్తాం.\nమీరు టికెట్ కూడా పెట్టవచ్చు.';

  @override
  String get loginHelpTitle => 'సైన్ ఇన్‌లో సహాయం కావాలా?';

  @override
  String get loginHelpOtpHeading => 'OTP రావడం లేదా?';

  @override
  String get loginHelpOtp1 => 'మీ మొబైల్ నంబర్ సరిగ్గా ఉందో చూడండి.';

  @override
  String get loginHelpOtp2 =>
      'నెట్‌వర్క్ సిగ్నల్ ఉందో చూసి, ఒక నిమిషం వేచి ఉండండి.';

  @override
  String get loginHelpOtp3 => 'టైమర్ ముగిశాక OTP మళ్లీ పంపండి నొక్కండి.';

  @override
  String get loginHelpOtp4 => 'మీ OTP ని ఎవరికీ చెప్పకండి.';

  @override
  String get loginHelpHours => 'సపోర్ట్ సమయాలు';

  @override
  String get callSupport => 'సపోర్ట్‌కు కాల్ చేయండి';

  @override
  String get whatsAppSupport => 'వాట్సాప్ సపోర్ట్';

  @override
  String get liveHelpTitle => 'ఈ ట్రిప్‌లో సహాయం';

  @override
  String get shareLiveTrip => 'లైవ్ ట్రిప్ షేర్ చేయండి';

  @override
  String get callHelpline => 'హెల్ప్‌లైన్‌కు కాల్ చేయండి';

  @override
  String emergencyCall(String number) {
    return 'అత్యవసర $number';
  }

  @override
  String helpWhatsAppRideMessage(String rideId) {
    return 'నమస్తే ప్రిలా, నా రైడ్ (ID: $rideId) గురించి సహాయం కావాలి.';
  }

  @override
  String get helpRideIdLabel => 'రైడ్ ID';

  @override
  String get appShortcuts => 'యాప్ షార్ట్‌కట్‌లు';

  @override
  String get appShortcutsSub => 'హోమ్ లాంచర్‌లో షార్ట్‌కట్‌లను సృష్టించండి';

  @override
  String get shortcutBookRide => 'రైడ్ బుక్ చేయండి';

  @override
  String get shortcutRideHome => 'ఇంటికి రైడ్';

  @override
  String get shortcutRideWork => 'పనికి రైడ్';

  @override
  String get shortcutYourRides => 'మీ రైడ్‌లు';

  @override
  String get shortcutFavEmptyTitle => 'ఇంకా ఇష్టమైన స్థలాలు జోడించలేదు';

  @override
  String get shortcutFavEmptySub =>
      'మీ హోమ్ స్క్రీన్‌పై 1-ట్యాప్ షార్ట్‌కట్ సృష్టించడానికి ముందుగా ఒక ఇష్టమైన స్థలాన్ని జోడించండి.';

  @override
  String get shortcutAddFavourite => 'ఇష్టమైన స్థలాన్ని జోడించండి';

  @override
  String get shortcutAddAnother => '+ మరో ఇష్టమైన స్థలాన్ని జోడించండి';

  @override
  String get shortcutPin => 'పిన్';

  @override
  String get shortcutPinRequested =>
      'షార్ట్‌కట్ అభ్యర్థించబడింది. మీ హోమ్ స్క్రీన్‌లో నిర్ధారించండి.';

  @override
  String get shortcutUnsupported =>
      'మీ లాంచర్ షార్ట్‌కట్‌లను పిన్ చేయలేదు. బదులుగా త్వరిత చర్యల కోసం Prila యాప్ ఐకాన్‌ను నొక్కి పట్టుకోండి.';

  @override
  String get shortcutPinError =>
      'షార్ట్‌కట్ సృష్టించలేకపోయాము. బదులుగా త్వరిత చర్యల కోసం Prila యాప్ ఐకాన్‌ను నొక్కి పట్టుకోండి.';

  @override
  String get shortcutNote =>
      'త్వరిత ప్రాప్యత కోసం Prila యాప్ ఐకాన్‌ను నొక్కి పట్టుకోవచ్చు.';

  @override
  String get shortcutPlaceGone =>
      'ఆ స్థలం ఇకపై సేవ్ చేయబడలేదు. బదులుగా మీ గమ్యాన్ని శోధించండి.';

  @override
  String get creditsAvailable => 'అందుబాటులో ఉన్న ప్రిలా క్రెడిట్స్';

  @override
  String creditsExpiresOn(String amount, String date) {
    return '$amount $dateన గడువు ముగుస్తుంది';
  }

  @override
  String get creditsNote =>
      'క్యాష్‌బ్యాక్ & రైడ్ రీఫండ్‌లు ఇక్కడ కనిపిస్తాయి · రిఫరల్ రివార్డ్‌లు కూపన్లుగా ఇవ్వబడతాయి';

  @override
  String get creditsViewCoupons => 'కూపన్లు చూడండి';

  @override
  String get creditsFilterAll => 'అన్నీ';

  @override
  String get creditsFilterEarned => 'సంపాదించినవి';

  @override
  String get creditsFilterUsed => 'వాడినవి';

  @override
  String get creditsActivity => 'కార్యకలాపం';

  @override
  String get creditsKindReferral => 'రిఫరల్ రివార్డ్';

  @override
  String get creditsKindCashback => 'క్యాష్‌బ్యాక్';

  @override
  String get creditsKindRideDiscount => 'రైడ్ డిస్కౌంట్ వర్తింపజేయబడింది';

  @override
  String get creditsKindEarned => 'క్రెడిట్స్ జోడించబడ్డాయి';

  @override
  String get creditsKindUsed => 'క్రెడిట్స్ వాడబడ్డాయి';

  @override
  String get creditsEmptyTitle => 'ఇంకా క్రెడిట్ కార్యకలాపం లేదు';

  @override
  String get creditsEmptySub =>
      'రిఫరల్ రివార్డ్‌లు మీ కూపన్లలో చేరతాయి. క్యాష్‌బ్యాక్ మరియు రీఫండ్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get creditsFilterEmpty => 'ఈ వీక్షణలో ఇంకా ఏమీ లేదు.';

  @override
  String get sosEmergencyTitle => 'అత్యవసర SOS';

  @override
  String get sosEmergencySubtitle =>
      'మీ లైవ్ లొకేషన్‌తో Prila సేఫ్టీకి అలర్ట్ పంపుతాము.';

  @override
  String sosCountdown(int seconds) {
    return '$secondsసె.లో SOS అలర్ట్ పంపబడుతుంది…';
  }

  @override
  String get sosSendNow => 'ఇప్పుడే SOS అలర్ట్ పంపండి';

  @override
  String get sosSending => 'SOS అలర్ట్ పంపుతోంది…';

  @override
  String get sosSentLive =>
      'SOS పంపబడింది · Prila సేఫ్టీతో లైవ్ లొకేషన్ షేర్ అవుతోంది';

  @override
  String sosCallEmergency(String number) {
    return 'అత్యవసర కాల్ ($number)';
  }

  @override
  String get sosCallSafety => 'Prila సేఫ్టీ సపోర్ట్‌కు కాల్ చేయండి';

  @override
  String get sosShareLocation => 'లైవ్ లొకేషన్ షేర్ చేయండి (వాట్సాప్ / SMS)';

  @override
  String get sosStopSharing => 'నేను సురక్షితంగా ఉన్నాను, షేరింగ్ ఆపండి';

  @override
  String get sosLocationOff =>
      'లొకేషన్ ఆఫ్‌లో ఉంది, అందుకే మీరు ఎక్కడ ఉన్నారో షేర్ చేయలేము. GPS ఆన్ చేయండి లేదా కింద అత్యవసర కాల్ చేయండి.';

  @override
  String get sosLocationDenied =>
      'మీరు ఎక్కడ ఉన్నారో షేర్ చేయడానికి లొకేషన్ అనుమతి అవసరం. అనుమతించండి లేదా కింద అత్యవసర కాల్ చేయండి.';

  @override
  String get sosLocationDeniedForever =>
      'Prilaకు లొకేషన్ బ్లాక్ చేయబడింది. యాప్ సెట్టింగ్‌లలో ఆన్ చేయండి లేదా కింద అత్యవసర కాల్ చేయండి.';

  @override
  String get sosLocationUnavailable =>
      'ఇంకా మీ లొకేషన్ దొరకలేదు. మళ్లీ ప్రయత్నించండి లేదా కింద అత్యవసర కాల్ చేయండి.';

  @override
  String get sosSendFailed =>
      'SOS అలర్ట్ పంపలేకపోయాము. మళ్లీ ప్రయత్నించండి లేదా కింద అత్యవసర కాల్ చేయండి.';

  @override
  String sosShareMessage(String link) {
    return 'అత్యవసరం: నా Prila రైడ్‌లో నాకు సహాయం కావాలి. లైవ్ లొకేషన్: $link';
  }

  @override
  String sosSharePilot(String pilot) {
    return 'పైలట్: $pilot';
  }

  @override
  String get sosShareCopied =>
      'వాట్సాప్ లేదా SMS తెరవలేకపోయాము. బదులుగా సందేశం కాపీ చేయబడింది.';

  @override
  String sosShareWithContact(String name) {
    return '$nameతో లైవ్ లొకేషన్ షేర్ చేయండి';
  }

  @override
  String get sosContactDefaultName => 'మీ అత్యవసర కాంటాక్ట్';

  @override
  String get sosGateTitle => 'అత్యవసర సహాయం కావాలా?';

  @override
  String sosGateHelper(int seconds) {
    return 'స్లైడ్ చేశాక $seconds సెకన్లలో SOS అలర్ట్ పంపబడుతుంది. ఆలోపు రద్దు చేయవచ్చు.';
  }

  @override
  String get sosGateNothingSent =>
      'ఊరికే చూస్తున్నారా? దీన్ని మూసివేయండి. ఇంకా ఏమీ పంపలేదు.';

  @override
  String get sosGateSlide => 'SOS కోసం స్లైడ్ చేయండి';

  @override
  String get sosGateSlideHint =>
      'SOS అలర్ట్‌ను ప్రారంభిస్తుంది. పంపే ముందు రద్దు చేయవచ్చు.';

  @override
  String get sosGateTapInstead => 'స్లైడ్ చేయలేకపోతున్నారా? ఇక్కడ నొక్కండి';

  @override
  String get sosGateTapConfirm => 'అవును, SOS ప్రారంభించండి';

  @override
  String get updateContactSupport =>
      'ఇంకా అప్‌డేట్ కావడం లేదా? ప్రిలా సపోర్ట్‌ను సంప్రదించండి, మేము సహాయం చేస్తాము.';

  @override
  String get errorSignInAgain => 'దయచేసి మళ్లీ సైన్ ఇన్ చేయండి';

  @override
  String get errorTooManyRequests =>
      'చాలా ఎక్కువ అభ్యర్థనలు. కాసేపు ఆగి మళ్లీ ప్రయత్నించండి.';

  @override
  String get promoImageLabel => 'ఆఫర్';

  @override
  String get promoDismiss => 'ఈ ఆఫర్‌ను దాచు';

  @override
  String get settingsDeleteAccountBodyPermanent =>
      'మీ ఖాతా వెంటనే శాశ్వతంగా మూసివేయబడుతుంది. మీ ఒక్కసారి పునరుద్ధరణ ఇప్పటికే వాడబడింది, కాబట్టి ఈ ఖాతాను మళ్లీ ఎప్పటికీ పునరుద్ధరించలేము.';

  @override
  String get accountDeletedTitle => 'ఖాతా తొలగించబడింది';

  @override
  String get accountDeletedRestoreBody =>
      'దీన్ని ఆటోమేటిక్‌గా తిరిగి పొందలేరు—తిరిగి కావాలనుకుంటే, దయచేసి మా సపోర్ట్ బృందానికి ఇమెయిల్ చేయండి. ఈ పునరుద్ధరణ ఒక్కసారి మాత్రమే చేయగలం.';

  @override
  String get accountPermanentlyDeletedTitle => 'ఖాతా శాశ్వతంగా తొలగించబడింది';

  @override
  String get accountPermanentlyDeletedBody =>
      'మీ ఒక్కసారి పునరుద్ధరణ అభ్యర్థన ఇప్పటికే వాడబడినందున, ఈ ఖాతాను మళ్లీ పునరుద్ధరించలేము.';

  @override
  String get accountDeletedEmailSupport => 'సపోర్ట్‌కు ఇమెయిల్';

  @override
  String get accountDeletedDone => 'పూర్తయింది';

  @override
  String get accountDeletedOk => 'సరే';

  @override
  String get accountDeletedCopyEmail => 'ఇమెయిల్ చిరునామా కాపీ చేయండి';

  @override
  String get accountDeletedEmailCopied => 'ఇమెయిల్ చిరునామా కాపీ అయింది';

  @override
  String get accountDeletedNoMailApp =>
      'ఇమెయిల్ యాప్ కనబడలేదు. సపోర్ట్ ఇమెయిల్ చిరునామాను కాపీ చేశాం: ఏదైనా ఇమెయిల్ యాప్‌లో పేస్ట్ చేయండి.';

  @override
  String get accountDeletedLoginError => 'ఈ ఖాతా తొలగించబడింది.';

  @override
  String accountRestoreEmailBody(String phone) {
    return 'నమస్తే Prila సపోర్ట్,\n\nదయచేసి తొలగించిన నా Prila ఖాతాను పునరుద్ధరించండి.\nనమోదైన ఫోన్ నంబర్: $phone\n\nధన్యవాదాలు.';
  }
}
