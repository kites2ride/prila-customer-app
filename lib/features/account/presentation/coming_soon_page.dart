import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/account/presentation/account_feature_page.dart';

/// Screens the Account tab links to that do not exist yet (Earn with Prila).
/// A friendly "coming soon" page instead of a dead tap.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.id});
  final String id;

  static const _items = <String, AccountItem>{
    'earn': AccountItem(
      id: 'earn',
      title: LocalizedText({'en': 'Earn by driving or delivering', 'te': 'డ్రైవింగ్ లేదా డెలివరీతో సంపాదించండి'}),
      subtitle: LocalizedText({'en': 'Join as a Prila Captain', 'te': 'ప్రిలా కెప్టెన్‌గా చేరండి'}),
      icon: 'bike',
      status: AccountItemStatus.soon,
    ),
  };

  static bool knows(String id) => _items.containsKey(id);

  @override
  Widget build(BuildContext context) {
    final item = _items[id] ?? _items['earn']!;
    return AccountItemView(item: item, onBack: () => context.canPop() ? context.pop() : context.go('/home'));
  }
}
