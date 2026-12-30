import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/pilot_info_card.dart';
import 'package:customer/features/chat/data/chat_repository.dart';
import 'package:customer/features/chat/domain/chat_message.dart';
import 'package:customer/features/chat/presentation/ride_chat_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ChatMessage _m(String id, String role, String body, int minute) =>
    ChatMessage(id: id, senderRole: role, body: body, createdAt: DateTime.utc(2026, 1, 1, 10, minute));

class _FakeRepo implements ChatRepository {
  _FakeRepo({this.items = const [], this.canSend = true, this.enabled = true, this.status = 'pilot_arriving'});
  List<ChatMessage> items;
  bool canSend;
  bool enabled;
  String status;
  Object? sendError;
  final sent = <String>[];

  @override
  Future<ChatThread> list(String rideId, {DateTime? after}) async => ChatThread(
    items: after == null ? items : items.where((m) => m.createdAt.isAfter(after)).toList(),
    canSend: canSend,
    enabled: enabled,
    status: status,
  );

  @override
  Future<ChatMessage> send(String rideId, String body) async {
    if (sendError != null) throw sendError!;
    sent.add(body);
    final m = _m('s${sent.length}', 'rider', body, 30 + sent.length);
    items = [...items, m];
    return m;
  }
}

Widget _host(_FakeRepo repo, {Locale locale = const Locale('en'), ThemeMode mode = ThemeMode.light}) => ProviderScope(
  overrides: [chatRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(
    theme: PrilaTheme.light(),
    darkTheme: PrilaTheme.dark(),
    themeMode: mode,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const RideChatPage(rideId: 'r1'),
  ),
);

void main() {
  group('chat model', () {
    test('fromJson rejects incomplete payloads', () {
      expect(ChatMessage.fromJson({'id': 'a', 'senderRole': 'pilot', 'body': 'hi', 'createdAt': '2026-01-01T10:00:00Z'})?.body, 'hi');
      expect(ChatMessage.fromJson({'id': 'a', 'senderRole': 'pilot', 'body': 'hi'}), isNull);
    });

    test('merge de-duplicates by id and keeps time order', () {
      final out = mergeChatMessages([_m('a', 'rider', '1', 1), _m('b', 'pilot', '2', 3)], [_m('b', 'pilot', '2', 3), _m('c', 'pilot', '0', 2)]);
      expect(out.map((m) => m.id), ['a', 'c', 'b']);
    });

    test('chat is open only from assignment until the trip starts', () {
      expect(kChatOpenStatuses, {'pilot_assigned', 'pilot_arriving', 'pilot_arrived'});
    });
  });

  testWidgets('shows messages, sends a quick reply and typed text', (tester) async {
    final repo = _FakeRepo(items: [_m('a', 'pilot', 'On the way', 1)]);
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.text('Chat with Captain'), findsOneWidget);
    expect(find.text('On the way'), findsOneWidget);

    await tester.tap(find.text('Where are you?'));
    await tester.pumpAndSettle();
    expect(repo.sent, ['Where are you?']);
    expect(find.text('Where are you?'), findsNWidgets(2)); // chip + bubble

    await tester.enterText(find.byType(TextField), '  Blue shirt  ');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(repo.sent.last, 'Blue shirt');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    await tester.pumpWidget(const SizedBox()); // dispose the poll timer
  });

  testWidgets('a closed ride locks the input with a notice; switched off says unavailable', (tester) async {
    final repo = _FakeRepo(items: [_m('a', 'pilot', 'Reached', 1)], canSend: false, status: 'completed');
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.text('Chat is closed for this ride.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Reached'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await tester.pumpWidget(_host(_FakeRepo(canSend: false, enabled: false)));
    await tester.pumpAndSettle();
    expect(find.text('Chat is not available right now.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a rejected send explains why and re-reads the thread', (tester) async {
    final repo = _FakeRepo()..sendError = const ServerFailure('closed', code: 'CHAT_CLOSED');
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.textContaining('No messages yet'), findsOneWidget);
    repo.canSend = false;
    await tester.tap(find.text('Where are you?'));
    await tester.pumpAndSettle();
    expect(find.text('Chat is closed for this ride.'), findsWidgets); // snackbar + notice
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Telugu, dark mode and a small phone with the keyboard open do not overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
    addTearDown(tester.view.reset);
    final long = List.generate(12, (i) => _m('m$i', i.isEven ? 'pilot' : 'rider', 'సందేశం ' * 12, i));
    await tester.pumpWidget(_host(_FakeRepo(items: long), locale: const Locale('te'), mode: ThemeMode.dark));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('కెప్టెన్‌తో చాట్'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pilot card shows a >=48dp Chat button only when onChat is given', (tester) async {
    var taps = 0;
    Widget card({VoidCallback? onChat}) => MaterialApp(
      theme: PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: Center(child: PilotInfoCard(pilot: const {'name': 'Ravi', 'vehicleNumber': 'TS09AB1234'}, onChat: onChat))),
    );
    await tester.pumpWidget(card(onChat: () => taps++));
    final chat = find.byTooltip('Chat with Captain');
    expect(tester.getSize(find.descendant(of: chat, matching: find.byType(InkWell))).width, greaterThanOrEqualTo(48));
    await tester.tap(chat);
    expect(taps, 1);
    await tester.pumpWidget(card());
    expect(find.byTooltip('Chat with Captain'), findsNothing);
  });
}
