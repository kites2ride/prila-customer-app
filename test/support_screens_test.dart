import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/domain/support_ticket.dart';
import 'package:customer/features/support/presentation/faqs_page.dart';
import 'package:customer/features/support/presentation/my_conversations_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Widget _host(Widget child, {List<Override> overrides = const []}) => ProviderScope(
      overrides: [
        riderPhoneProvider.overrideWith((_) async => '9876543210'),
        ...overrides,
      ],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );

void main() {
  testWidgets('SettingsPage rows + Help button, no Dark Mode / Language', (tester) async {
    await tester.pumpWidget(_host(const SettingsPage()));
    await tester.pump(const Duration(milliseconds: 300));
    for (final t in ['Settings', 'Profile', 'Saved Places', 'About', 'Logout', 'Delete Account', 'Help']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.byIcon(LucideIcons.circleHelp), findsOneWidget);
    expect(find.byIcon(LucideIcons.trash2), findsOneWidget);
    expect(find.text('Dark Mode'), findsNothing);
    expect(find.text('Language'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Help opens FAQs; Tickets opens an image-free empty My Conversations', (tester) async {
    await tester.pumpWidget(_host(
      const SettingsPage(),
      overrides: [supportTicketsProvider.overrideWith((_) async => <SupportTicket>[])],
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(find.text('FAQs'), findsOneWidget);
    for (final t in ['Rides & Fares', 'Account & App', 'Referrals & Coupons', 'Safety & Emergency']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    expect(find.byType(MyConversationsPage), findsOneWidget);
    expect(find.text('No tickets to show'), findsOneWidget);
    expect(find.text('Tickets that you raise in future will be shown here'), findsOneWidget);
    expect(find.text('Raise a Ticket'), findsOneWidget);
    expect(find.byIcon(LucideIcons.ticket), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.getSize(find.byKey(const Key('tickets-empty-icon'))), const Size(64, 64));
  });

  testWidgets('FaqsPage Tickets pill navigates to MyConversationsPage', (tester) async {
    await tester.pumpWidget(_host(
      const FaqsPage(),
      overrides: [supportTicketsProvider.overrideWith((_) async => <SupportTicket>[])],
    ));
    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    expect(find.byType(MyConversationsPage), findsOneWidget);
  });

  testWidgets('MyConversationsPage lists tickets with status, category and reply', (tester) async {
    final tickets = [
      SupportTicket(
        id: '1',
        ticketCode: 'TKT-AB12CD',
        category: 'RIDE_FARE',
        subject: 'Charged twice',
        message: 'x',
        status: 'resolved',
        adminReply: 'Refund issued',
        createdAt: DateTime(2026, 12, 1, 10, 30),
      ),
      const SupportTicket(id: '2', ticketCode: 'TKT-ZZ99YY', category: 'OTHER', subject: 'Other thing', message: 'y', status: 'open'),
    ];
    await tester.pumpWidget(_host(const MyConversationsPage(), overrides: [supportTicketsProvider.overrideWith((_) async => tickets)]));
    await tester.pumpAndSettle();
    expect(find.text('TKT-AB12CD'), findsOneWidget);
    expect(find.text('Charged twice'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Rides & Fares'), findsOneWidget);
    expect(find.text('Refund issued'), findsOneWidget);
    expect(find.text('No tickets to show'), findsNothing);
  });
}
