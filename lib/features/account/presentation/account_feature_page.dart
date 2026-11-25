import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/account/presentation/account_icons.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Generic, server-described page for an Account item (route `/account/:slug`).
/// All text comes from the menu config. When a feature gets a real screen, register a dedicated
/// route for its id above this one in `app_router.dart`.
class AccountItemPage extends ConsumerWidget {
  const AccountItemPage({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = ref.watch(bootstrapProvider).valueOrNull?.account ?? AccountMenu.empty;
    final item = menu.find(slug);
    void back() => context.canPop() ? context.pop() : context.go('/home');
    if (item == null) {
      return Scaffold(
        appBar: AppBar(leading: BackButton(onPressed: back)),
        body: EmptyState(message: AppLocalizations.of(context).acctSoonBody, icon: LucideIcons.hourglass),
      );
    }
    return AccountItemView(item: item, onBack: back);
  }
}

/// Pure view (no providers) so it is easy to test.
class AccountItemView extends StatelessWidget {
  const AccountItemView({super.key, required this.item, required this.onBack});
  final AccountItem item;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    final subtitle = item.subtitle.resolve(lang);
    final body = item.body.resolve(lang);
    final soon = item.status == AccountItemStatus.soon;
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: onBack), title: Text(item.title.resolve(lang))),
      body: PrilaFormLayout(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 32),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.bgSecondary,
              border: Border.all(color: colors.borderDefault),
            ),
            child: Icon(accountIcon(item.icon), size: 40, color: colors.textPrimary),
          ),
          const SizedBox(height: PrilaSpace.xxl),
          if (soon) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: colors.bgSecondary, borderRadius: BorderRadius.circular(PrilaRadius.pill)),
              child: Text(l10n.acctSoonTitle, style: text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 16),
          ],
          Text(item.title.resolve(lang), textAlign: TextAlign.center, style: text.headlineSmall),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 16),
          Text(body.isNotEmpty ? body : (soon ? l10n.acctSoonBody : ''), textAlign: TextAlign.center, style: text.bodySmall),
        ],
      ),
    );
  }
}
