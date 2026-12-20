import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/features/rides/presentation/trip_details_page.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/domain/support_ticket.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/faqs_page.dart';
import 'package:customer/features/support/presentation/live_trip_help_sheet.dart';
import 'package:customer/features/support/presentation/login_help_sheet.dart';
import 'package:customer/features/support/presentation/my_conversations_page.dart';
import 'package:customer/l10n/app_localizations.dart';

import 'helpers/support_fakes.dart';

class _FakeSupportRepo extends SupportRepository {
  _FakeSupportRepo() : super(Dio());
  final created = <Map<String, String?>>[];

  @override
  Future<void> createTicket({required String category, required String subject, required String message, String? rideId}) async {
    created.add({'category': category, 'subject': subject, 'message': message, 'rideId': rideId});
  }
}

const _cfg = SupportConfig(phone: '+910000000001', whatsApp: '910000000002', hoursEn: '9 AM - 9 PM');

Widget _host(Widget child, {List<Override> overrides = const []}) => ProviderScope(
      key: UniqueKey(),
      overrides: [
        riderPhoneProvider.overrideWith((_) async => '9876543210'),
        supportConfigProvider.overrideWith(() => FixedSupportConfig(_cfg)),
        supportTicketsProvider.overrideWith((_) async => <SupportTicket>[]),
        ...overrides,
      ],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );

class _Opener extends StatelessWidget {
  const _Opener(this.help);
  final HelpContext help;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: TextButton(onPressed: () => HelpRouter.open(context, help), child: const Text('open'))),
      );
}

void main() {
  testWidgets('pre-login Help opens LoginHelpSheet without any auth', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // No riderPhoneProvider / session overrides: the sheet must not need them.
    await tester.pumpWidget(ProviderScope(
      overrides: [supportConfigProvider.overrideWith(() => FixedSupportConfig(_cfg))],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const PhoneLoginPage(),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('Help'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LoginHelpSheet), findsOneWidget);
    expect(find.text('Not getting your OTP?'), findsOneWidget);
    expect(find.text('9 AM - 9 PM'), findsOneWidget);
    expect(find.text('Call Support'), findsOneWidget);
    expect(find.text('WhatsApp Support'), findsOneWidget);
    expect(find.byType(FaqsPage), findsNothing);
  });

  testWidgets('Account Help (HelpRouter general) and Settings ? Help open the same FaqsPage', (tester) async {
    await tester.pumpWidget(_host(const _Opener(HelpContext.general())));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final fromAccount = tester.widget<FaqsPage>(find.byType(FaqsPage));
    expect(fromAccount.help, isA<GeneralHelp>());
    expect(find.text('Ride ID'), findsNothing);

    await tester.pumpWidget(_host(const SettingsPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    final fromSettings = tester.widget<FaqsPage>(find.byType(FaqsPage));
    expect(fromSettings.help, isA<GeneralHelp>());
    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    expect(find.byType(MyConversationsPage), findsOneWidget);
  });

  testWidgets('RideDetailsPage Help shows the Ride ID and sends rideId with the ticket', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeSupportRepo();
    await tester.pumpWidget(_host(
      TripDetailsPage(trip: {
        'id': '64f0c0ffee1234567890abcd',
        'status': 'completed',
        'serviceType': 'bike',
        'fareTotalPaise': 4425,
        'pickup': {'address': 'A', 'lat': 17.99, 'lng': 79.56},
        'drop': {'address': 'B', 'lat': 17.97, 'lng': 79.51},
      }),
      overrides: [supportRepositoryProvider.overrideWithValue(repo)],
    ));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Get help with this ride'), 200);
    await tester.tap(find.text('Get help with this ride'));
    await tester.pumpAndSettle();
    final page = tester.widget<FaqsPage>(find.byType(FaqsPage));
    expect(page.help.rideId, '64f0c0ffee1234567890abcd');
    expect(find.text('Ride ID'), findsOneWidget);
    // Trip/fare topics first.
    expect(tester.getTopLeft(find.text('Rides & Fares')).dy, lessThan(tester.getTopLeft(find.text('Account & App')).dy));

    await tester.tap(find.text('Rides & Fares'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How is my fare decided?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raise a Ticket'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Fare issue');
    await tester.enterText(find.byType(TextField).at(1), 'Charged more');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(repo.created, hasLength(1));
    expect(repo.created.single['rideId'], '64f0c0ffee1234567890abcd');
  });

  testWidgets('activeRide opens the live trip action sheet, not FAQs', (tester) async {
    await tester.pumpWidget(_host(const _Opener(HelpContext.activeRide('r1'))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(LiveTripHelpSheet), findsOneWidget);
    expect(find.byType(FaqsPage), findsNothing);
    expect(find.text('Share Live Trip'), findsOneWidget);
    expect(find.text('Call Helpline'), findsOneWidget);
  });

  test('HelpContext exposes ride ids and priority topics', () {
    expect(const HelpContext.general().rideId, isNull);
    expect(const HelpContext.ride('a').rideId, 'a');
    expect(const HelpContext.activeRide('b').rideId, 'b');
    expect(const HelpContext.kyc().priorityTopics, ['account']);
  });
}
