import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/support/help_router.dart';

/// Runs an already-validated [AccountAction] (see account_menu.dart for what the server may ask for).
/// Shared by the Account menu and the home promo banner.
Future<void> runAccountAction(
  BuildContext context,
  AccountAction action, {
  String? pageId,
  ValueChanged<int>? onSelectTab,
}) async {
  switch (action.type) {
    case AccountActionType.page:
      // A server-listed `help` item has no page of its own: it is the same Help as everywhere else.
      if (pageId == 'help') {
        await HelpRouter.open(context, const HelpContext.general());
      } else if (pageId != null) {
        context.push('/account/$pageId');
      }
    case AccountActionType.tab:
      final i = kAccountTabs[action.value];
      if (i != null) onSelectTab?.call(i);
    case AccountActionType.route:
      if (kAllowedAccountRoutes.contains(action.value)) context.push(action.value);
    case AccountActionType.url:
      final uri = Uri.tryParse(action.value);
      // Defence in depth: the parser already enforced https; check again at the point of use.
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
  }
}
