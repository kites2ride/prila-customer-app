import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/widgets/service_icon.dart';

/// Icon names the server may use for Account items. Unknown names fall back to a generic icon,
/// so a typo in the admin panel can never break the screen. Add names here (client release) to expose more.
const _icons = <String, IconData>{
  'rides': LucideIcons.receiptText,
  'wallet': LucideIcons.wallet,
  'bell': LucideIcons.bell,
  'offer': LucideIcons.tag,
  'card': LucideIcons.creditCard,
  'coin': LucideIcons.coins,
  'pass': LucideIcons.ticket,
  'badge': LucideIcons.award,
  'gift': LucideIcons.gift,
  'shield': LucideIcons.shieldCheck,
  'contacts': LucideIcons.contact,
  'umbrella': LucideIcons.umbrella,
  'claim': LucideIcons.fileWarning,
  'redeem': LucideIcons.heartHandshake,
  'work': LucideIcons.briefcase,
  'group': LucideIcons.users,
  'user': LucideIcons.user,
  'help': LucideIcons.circleHelp,
  'info': LucideIcons.info,
  'star': LucideIcons.star,
  'home': LucideIcons.house,
  'place': LucideIcons.mapPin,
  'language': LucideIcons.languages,
  'lock': LucideIcons.lock,
  'doc': LucideIcons.fileText,
};

/// `bike` reuses the motorcycle glyph of the Bike service so both look the same everywhere.
IconData accountIcon(String name) => name == 'bike' ? serviceIcon('bike') : (_icons[name] ?? LucideIcons.layoutGrid);
