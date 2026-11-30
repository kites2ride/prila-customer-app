import 'package:customer/features/account/domain/account_menu.dart';

class BootstrapConfig {
  const BootstrapConfig({
    required this.version,
    required this.maintenanceEnabled,
    required this.maintenanceMessage,
    required this.updateMode,
    required this.minBuild,
    required this.latestBuild,
    required this.storeUrl,
    required this.flags,
    required this.languages,
    required this.services,
    required this.cityName,
    this.cityTopic,
    required this.acceptTimeoutSec,
    this.boostStepPaise = 1000,
    this.boostMaxPaise = 0,
    this.supportPhone,
    this.termsUrl,
    this.privacyUrl,
    this.sosNumbers = const [],
    this.promoEnabled = false,
    this.promoTitle,
    this.promoBody,
    this.promoImageUrl,
    this.promoCta,
    this.promoAction,
    this.searchMinChars = 3,
    this.searchDebounceMs = 400,
    this.inServiceArea,
    this.serviceAreaMessage,
    this.account = AccountMenu.coreDefaults,
    this.minSignupAge = 17,
    this.studentMinAge = 17,
    this.studentMaxAge = 21,
  });

  final int version;
  final bool maintenanceEnabled;
  final String? maintenanceMessage;
  final String updateMode; // none | optional | required
  final int minBuild;
  final int latestBuild;
  final String storeUrl;
  final Map<String, bool> flags;
  final List<String> languages;
  final List<ServiceTile> services;
  final String? cityName;

  /// FCM topic for this city and app (`city_<slug>_customer`), built by the server. Null = none.
  final String? cityTopic;
  final int acceptTimeoutSec;

  /// "Raise your fare": step and total cap in paise, from the server's dispatch config.
  /// A server that does not send them (older backend) means the feature is off.
  final int boostStepPaise;
  final int boostMaxPaise;
  final String? supportPhone;

  /// https-only legal links from the `support` config (null when absent or not https).
  final String? termsUrl;
  final String? privacyUrl;
  final List<String> sosNumbers;
  final bool promoEnabled;
  final String? promoTitle;
  final String? promoBody;
  final String? promoImageUrl;
  final String? promoCta;

  /// Validated deep link of the promo (https or an allowlisted route); null → the banner has no button.
  final AccountAction? promoAction;

  /// Server-driven search tuning (maps config) — never hardcode business numbers.
  final int searchMinChars;
  final int searchDebounceMs;

  /// null = unknown (no location sent / enforcement off). Display hint only; the server enforces.
  final bool? inServiceArea;
  final String? serviceAreaMessage;

  /// Server-driven Account menu (empty = only the built-in rows show).
  final AccountMenu account;

  /// Server-driven age cutoffs (MIN_SIGNUP_AGE / STUDENT_MIN_AGE / STUDENT_MAX_AGE). Display hints only.
  final int minSignupAge;
  final int studentMinAge;
  final int studentMaxAge;

  factory BootstrapConfig.safeDefaults() => const BootstrapConfig(
    version: 0,
    maintenanceEnabled: false,
    maintenanceMessage: null,
    updateMode: 'none',
    minBuild: 0,
    latestBuild: 0,
    storeUrl: '',
    flags: {'wallet': false, 'online_payments': false, 'upi': false},
    languages: ['en', 'te'],
    services: [
      ServiceTile(type: 'bike', name: 'Bike Ride', order: 1),
      ServiceTile(type: 'auto', name: 'Auto Ride', order: 2),
      ServiceTile(type: 'parcel', name: 'Parcel', order: 3),
      ServiceTile(type: 'logistics', name: 'Logistics', order: 4),
    ],
    cityName: null,
    acceptTimeoutSec: 15,
    sosNumbers: ['112'],
  );

  factory BootstrapConfig.fromJson(Map<String, dynamic> json) {
    final update = (json['update'] as Map?)?.cast<String, dynamic>() ?? {};
    final maintenance =
        (json['maintenance'] as Map?)?.cast<String, dynamic>() ?? {};
    final city = (json['city'] as Map?)?.cast<String, dynamic>();
    final servicesRaw = (city?['services'] as List?) ?? const [];
    final flags = ((json['flags'] as Map?) ?? {}).map(
      (k, v) => MapEntry(k.toString(), v == true),
    );
    final matching =
        (json['matchingHints'] as Map?)?.cast<String, dynamic>() ?? {};
    final support = (json['support'] as Map?)?.cast<String, dynamic>() ?? {};
    final promo = (json['promo'] as Map?)?.cast<String, dynamic>() ?? {};
    final sosRaw = support['sosNumbers'] ?? support['sos'];
    final maps = (json['maps'] as Map?)?.cast<String, dynamic>() ?? {};
    final area = (json['serviceArea'] as Map?)?.cast<String, dynamic>();
    final age = (json['age'] as Map?)?.cast<String, dynamic>() ?? {};
    int ageOf(String k, int d) => age[k] is num ? (age[k] as num).toInt() : d;
    return BootstrapConfig(
      version: (json['version'] as num?)?.toInt() ?? 0,
      maintenanceEnabled: maintenance['enabled'] == true,
      maintenanceMessage: maintenance['message'] as String?,
      updateMode: (update['mode'] as String?) ?? 'none',
      minBuild: (update['minBuild'] as num?)?.toInt() ?? 0,
      latestBuild: (update['latestBuild'] as num?)?.toInt() ?? 0,
      storeUrl: (update['storeUrl'] as String?) ?? '',
      flags: flags,
      languages: ((json['languages'] as List?) ?? ['en', 'te'])
          .map((e) => e.toString())
          .toList(),
      services: servicesRaw
          .whereType<Map>()
          .map((e) => ServiceTile.fromJson(e.cast<String, dynamic>()))
          .toList(),
      cityName: city?['name'] as String?,
      cityTopic: ((json['topics'] as Map?)?['city'] as String?),
      acceptTimeoutSec: (matching['acceptTimeoutSec'] as num?)?.toInt() ?? 15,
      boostStepPaise:
          matching['boostStepPaise'] is num &&
              (matching['boostStepPaise'] as num) > 0
          ? (matching['boostStepPaise'] as num).toInt()
          : 1000,
      boostMaxPaise:
          matching['boostMaxPaise'] is num &&
              (matching['boostMaxPaise'] as num) > 0
          ? (matching['boostMaxPaise'] as num).toInt()
          : 0,
      supportPhone: support['phone'] as String?,
      termsUrl: _httpsOrNull(support['termsUrl']),
      privacyUrl: _httpsOrNull(support['privacyUrl']),
      sosNumbers: sosRaw is List
          ? sosRaw.map((e) => e.toString()).toList()
          : const ['112'],
      promoEnabled: promo['enabled'] == true,
      promoTitle: promo['title'] as String?,
      promoBody:
          promo['body'] as String? ??
          promo['cta'] as String? ??
          promo['subtitle'] as String?,
      promoImageUrl: promo['imageUrl'] as String?,
      promoCta:
          promo['cta'] is String && (promo['cta'] as String).trim().isNotEmpty
          ? (promo['cta'] as String).trim()
          : null,
      promoAction: AccountAction.fromLink(promo['deepLink']),
      searchMinChars: ((maps['autocompleteMinChars'] as num?)?.toInt() ?? 3)
          .clamp(1, 10),
      searchDebounceMs:
          ((maps['autocompleteDebounceMs'] as num?)?.toInt() ?? 400).clamp(
            150,
            2000,
          ),
      inServiceArea: area == null || area['enforced'] != true
          ? null
          : area['inService'] == true,
      serviceAreaMessage: area?['message'] as String?,
      account: json.containsKey('account')
          ? AccountMenu.fromJson(json['account'])
          : AccountMenu.coreDefaults,
      minSignupAge: ageOf('minSignupAge', 17),
      studentMinAge: ageOf('studentMinAge', 17),
      studentMaxAge: ageOf('studentMaxAge', 21),
    );
  }

  Map<String, dynamic> toJson() => {
    'age': {
      'minSignupAge': minSignupAge,
      'studentMinAge': studentMinAge,
      'studentMaxAge': studentMaxAge,
    },
    'version': version,
    'maintenance': {
      'enabled': maintenanceEnabled,
      'message': maintenanceMessage,
    },
    'update': {
      'mode': updateMode,
      'minBuild': minBuild,
      'latestBuild': latestBuild,
      'storeUrl': storeUrl,
    },
    'flags': flags,
    'languages': languages,
    'city': {
      'name': cityName,
      'services': services.map((e) => e.toJson()).toList(),
    },
    'topics': {'city': cityTopic},
    'matchingHints': {
      'acceptTimeoutSec': acceptTimeoutSec,
      'boostStepPaise': boostStepPaise,
      'boostMaxPaise': boostMaxPaise,
    },
    'support': {
      'phone': supportPhone,
      'termsUrl': termsUrl,
      'privacyUrl': privacyUrl,
    },
    'maps': {
      'autocompleteMinChars': searchMinChars,
      'autocompleteDebounceMs': searchDebounceMs,
    },
    'account': account.toJson(),
  };
}

class ServiceTile {
  const ServiceTile({
    required this.type,
    required this.name,
    required this.order,
    this.iconUrl,
    this.subtitle = LocalizedText.empty,
    this.badge = LocalizedText.empty,
    this.capacity,
  });

  final String type;
  final String name;
  final int order;
  final String? iconUrl;

  /// Optional one-line description from the server (per language). Empty → the app's default for the type.
  final LocalizedText subtitle;

  /// Optional tiny tag on the card (e.g. "Fastest"). Empty → the app's default for the type (bike = Fastest).
  final LocalizedText badge;

  /// Seats for passengers (server-driven). Null when the server does not say.
  final int? capacity;

  factory ServiceTile.fromJson(Map<String, dynamic> json) => ServiceTile(
    type: json['type'] as String? ?? '',
    name: json['name'] as String? ?? '',
    order: (json['order'] as num?)?.toInt() ?? 0,
    iconUrl: json['iconUrl'] as String?,
    subtitle: LocalizedText.parse(json['subtitle'], maxLen: 40),
    badge: LocalizedText.parse(json['badge'], maxLen: 14),
    capacity: json['capacity'] is num
        ? (json['capacity'] as num).toInt()
        : null,
  );

  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'order': order,
    'iconUrl': iconUrl,
    'subtitle': subtitle.toJson(),
    'badge': badge.toJson(),
    'capacity': capacity,
  };
}

String? _httpsOrNull(Object? v) {
  if (v is! String) return null;
  final u = Uri.tryParse(v.trim());
  return u != null &&
          u.scheme == 'https' &&
          u.host.isNotEmpty &&
          u.userInfo.isEmpty
      ? u.toString()
      : null;
}
