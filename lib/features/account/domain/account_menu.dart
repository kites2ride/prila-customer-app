/// Server-driven Account menu (bootstrap `account` key).
///
/// Everything here is UNTRUSTED input from the network/cache, so parsing is strict:
///  - ids must match [_slugRe]; icons come from a client allowlist (unknown → default);
///  - colours must be `#RRGGBB`; text is rendered as plain text only (never HTML);
///  - actions are limited to: open the generic page, switch a tab, open an allowlisted
///    in-app route, or open an **https** URL. Anything else drops the item.
/// A bad item is skipped; a bad payload yields an empty menu (the app still works).
library;

final _slugRe = RegExp(r'^[a-z0-9][a-z0-9-]{0,39}$');
final _hexRe = RegExp(r'^#[0-9a-fA-F]{6}$');

/// In-app routes the server may link to. Add here (client release) before ops can use one.
const kAllowedAccountRoutes = {'/notifications', '/saved-places', '/coupons'};

/// Tabs the server may switch to.
const kAccountTabs = {'rides': 1, 'wallet': 2};

/// Text per language, e.g. `{"en": "Offers", "te": "ఆఫర్లు"}`. A plain string is treated as English.
class LocalizedText {
  const LocalizedText(this._byLang);
  final Map<String, String> _byLang;

  static const empty = LocalizedText({});

  bool get isEmpty => _byLang.isEmpty;

  /// language → English → anything → ''.
  String resolve(String lang) => _byLang[lang] ?? _byLang['en'] ?? (_byLang.values.isEmpty ? '' : _byLang.values.first);

  static LocalizedText parse(Object? raw, {int maxLen = 200}) {
    if (raw is String) {
      final t = _clean(raw, maxLen);
      return t.isEmpty ? empty : LocalizedText({'en': t});
    }
    if (raw is Map) {
      final out = <String, String>{};
      raw.forEach((k, v) {
        if (k is String && v is String && RegExp(r'^[a-z]{2,3}$').hasMatch(k)) {
          final t = _clean(v, maxLen);
          if (t.isNotEmpty) out[k] = t;
        }
      });
      return LocalizedText(out);
    }
    return empty;
  }

  static String _clean(String s, int maxLen) {
    final t = s.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ').trim();
    return t.length > maxLen ? t.substring(0, maxLen) : t;
  }

  Map<String, dynamic> toJson() => _byLang;
}

enum AccountLayout { tiles, list, hero }

enum AccountItemStatus { live, soon }

enum AccountActionType { page, tab, route, url }

class AccountAction {
  const AccountAction(this.type, [this.value = '']);
  final AccountActionType type;
  final String value;

  static AccountAction? parse(Object? raw, String id) {
    if (raw == null) return const AccountAction(AccountActionType.page);
    if (raw is! Map) return null;
    final value = (raw['value'] ?? '').toString();
    switch (raw['type']) {
      case 'page':
        return const AccountAction(AccountActionType.page);
      case 'tab':
        return kAccountTabs.containsKey(value) ? AccountAction(AccountActionType.tab, value) : null;
      case 'route':
        return kAllowedAccountRoutes.contains(value) ? AccountAction(AccountActionType.route, value) : null;
      case 'url':
        final uri = Uri.tryParse(value);
        if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty) {
          return AccountAction(AccountActionType.url, value);
        }
        return null;
    }
    return null;
  }

  /// A promo/deep link: an allowlisted in-app route, or an https URL. Anything else → null.
  static AccountAction? fromLink(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    if (raw.startsWith('/')) return kAllowedAccountRoutes.contains(raw) ? AccountAction(AccountActionType.route, raw) : null;
    if (raw.startsWith('prila://')) {
      // Admin dropdown values: prila://rides, prila://wallet (tabs), prila://offers, prila://notifications, prila://saved-places.
      final target = raw.substring('prila://'.length).split(RegExp(r'[?#/]')).first.toLowerCase();
      if (kAccountTabs.containsKey(target)) return AccountAction(AccountActionType.tab, target);
      // prila://offers → Coupons (the promo banner falls back to the Wallet tab when coupons are off).
      if (target == 'offers') return const AccountAction(AccountActionType.route, '/coupons');
      final route = '/$target';
      return kAllowedAccountRoutes.contains(route) ? AccountAction(AccountActionType.route, route) : null;
    }
    return parse({'type': 'url', 'value': raw}, '');
  }

  Map<String, dynamic> toJson() => {'type': type.name, 'value': value};
}

class AccountItem {
  const AccountItem({
    required this.id,
    required this.title,
    this.subtitle = LocalizedText.empty,
    this.body = LocalizedText.empty,
    this.icon = '',
    this.tint,
    this.status = AccountItemStatus.live,
    this.flag,
    this.action = const AccountAction(AccountActionType.page),
  });

  final String id;
  final LocalizedText title;
  final LocalizedText subtitle;

  /// Long text for the generic detail page.
  final LocalizedText body;
  final String icon;

  /// ARGB int, null = theme primary.
  final int? tint;
  final AccountItemStatus status;

  /// Optional feature flag; the item is hidden unless `flags[flag] == true`.
  final String? flag;
  final AccountAction action;

  static AccountItem? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String || !_slugRe.hasMatch(id)) return null;
    if (raw['enabled'] == false) return null;
    final title = LocalizedText.parse(raw['title'], maxLen: 60);
    if (title.isEmpty) return null;
    final action = AccountAction.parse(raw['action'], id);
    if (action == null) return null;
    final tintRaw = raw['tint'];
    final flag = raw['flag'];
    return AccountItem(
      id: id,
      title: title,
      subtitle: LocalizedText.parse(raw['subtitle'], maxLen: 90),
      body: LocalizedText.parse(raw['body'], maxLen: 600),
      icon: raw['icon'] is String ? raw['icon'] as String : '',
      tint: tintRaw is String && _hexRe.hasMatch(tintRaw) ? int.parse('FF${tintRaw.substring(1)}', radix: 16) : null,
      status: raw['status'] == 'soon' ? AccountItemStatus.soon : AccountItemStatus.live,
      flag: flag is String && flag.isNotEmpty && flag.length <= 40 ? flag : null,
      action: action,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title.toJson(),
        'subtitle': subtitle.toJson(),
        'body': body.toJson(),
        'icon': icon,
        if (tint != null) 'tint': '#${(tint! & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
        'status': status.name,
        if (flag != null) 'flag': flag,
        'action': action.toJson(),
      };
}

class AccountSection {
  const AccountSection({required this.id, required this.title, required this.layout, required this.items});
  final String id;
  final LocalizedText title;
  final AccountLayout layout;
  final List<AccountItem> items;

  static AccountSection? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    if (id is! String || !_slugRe.hasMatch(id)) return null;
    final layout = switch (raw['layout']) {
      'tiles' => AccountLayout.tiles,
      'hero' => AccountLayout.hero,
      _ => AccountLayout.list,
    };
    final items = (raw['items'] is List ? raw['items'] as List : const []).map(AccountItem.tryParse).whereType<AccountItem>().take(24).toList();
    return AccountSection(id: id, title: LocalizedText.parse(raw['title'], maxLen: 40), layout: layout, items: items);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title.toJson(),
        'layout': layout.name,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class AccountMenu {
  const AccountMenu(this.sections);
  final List<AccountSection> sections;

  static const empty = AccountMenu([]);

  /// Used when the server sends no `account` key. The Account screen has its own fixed rows
  /// (Help, Safety & SOS, Saved Places, Notifications, ...), so there are no extra server sections.
  static const coreDefaults = AccountMenu.empty;

  factory AccountMenu.fromJson(Object? raw) {
    if (raw is! Map) return empty;
    final sections = (raw['sections'] is List ? raw['sections'] as List : const [])
        .map(AccountSection.tryParse)
        .whereType<AccountSection>()
        .where((s) => s.items.isNotEmpty)
        .take(12)
        .toList();
    return AccountMenu(sections);
  }

  /// Items the rider may see (flag gating) in a section.
  static List<AccountItem> visible(AccountSection s, Map<String, bool> flags) =>
      s.items.where((i) => i.flag == null || flags[i.flag] == true).toList();

  AccountItem? find(String id) {
    for (final s in sections) {
      for (final i in s.items) {
        if (i.id == id) return i;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {'sections': sections.map((e) => e.toJson()).toList()};
}
