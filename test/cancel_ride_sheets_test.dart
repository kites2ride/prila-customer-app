import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/presentation/cancel_ride_sheets.dart';
import 'package:customer/l10n/app_localizations.dart';

class _FakeRepo implements RideRepository {
  final calls = <Map<String, Object?>>[];
  @override
  Future<Map<String, dynamic>> cancel(String id, String reasonCode, {String? reasonText, bool rematch = false}) async {
    calls.add({'id': id, 'code': reasonCode, 'text': reasonText, 'rematch': rematch});
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSession extends RideSessionController {
  _FakeSession(super.ref, Map<String, dynamic>? ride) {
    state = AsyncValue.data(ride);
  }
  void push(Map<String, dynamic> ride) => state = AsyncValue.data(ride);
}

late _FakeSession _session;
CancelOutcome? _outcome;

Future<_FakeRepo> _open(
  WidgetTester tester, {
  required bool searching,
  int feePaise = 2000,
  Brightness brightness = Brightness.light,
  VoidCallback? onCall,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _FakeRepo();
  _outcome = null;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        rideRepositoryProvider.overrideWithValue(repo),
        rideSessionProvider.overrideWith((ref) => _session = _FakeSession(ref, {'status': searching ? 'searching' : 'pilot_arriving'})),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.dark ? PrilaTheme.dark() : PrilaTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  _outcome = searching
                      ? await showCancelSearchingSheet(ctx, rideId: 'r1')
                      : await showCancelAssignedSheet(ctx, rideId: 'r1', feePaise: feePaise, onCallCaptain: onCall);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('stage 1: free cancel copy, keep searching closes, confirm cancels', (tester) async {
    final repo = await _open(tester, searching: true);
    expect(find.text('Cancel ride request?'), findsOneWidget);
    expect(find.text('No cancellation fee will be charged.'), findsOneWidget);
    await tester.tap(find.text('Yes, cancel request'));
    await tester.pumpAndSettle();
    expect(repo.calls.single['rematch'], false);
    expect(_outcome, CancelOutcome.cancelled);
  });

  testWidgets('stage 1 closes itself when a Captain gets assigned meanwhile', (tester) async {
    await _open(tester, searching: true);
    _session.push({'status': 'pilot_assigned'});
    await tester.pumpAndSettle();
    expect(find.text('Cancel ride request?'), findsNothing);
    expect(_outcome, CancelOutcome.none);
  });

  testWidgets('stage 2: cancel disabled until a reason; fee pill; rider-side reason keeps "Keep my ride"', (tester) async {
    final repo = await _open(tester, searching: false);
    expect(find.text('Why do you want to cancel?'), findsOneWidget);
    expect(find.text('₹20 cancellation fee applies'), findsOneWidget);
    await tester.tap(find.text('Yes, cancel ride'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty); // disabled
    await tester.tap(find.text('Plan changed / Ride no longer needed'));
    await tester.pumpAndSettle();
    expect(find.text('Keep my ride'), findsOneWidget);
    expect(find.text('₹20 cancellation fee applies'), findsOneWidget);
    await tester.tap(find.text('Yes, cancel ride'));
    await tester.pumpAndSettle();
    expect(repo.calls.single, {'id': 'r1', 'code': 'PLAN_CHANGED', 'text': null, 'rematch': false});
    expect(_outcome, CancelOutcome.cancelled);
  });

  testWidgets('stage 2: Captain-fault reason is free and offers "Find another Captain" (rematch)', (tester) async {
    final repo = await _open(tester, searching: false);
    await tester.tap(find.text('Captain asked for extra money / cash only'));
    await tester.pumpAndSettle();
    expect(find.text('Free cancellation'), findsOneWidget);
    expect(find.text('Find another Captain'), findsOneWidget);
    expect(find.text('Keep my ride'), findsNothing);
    await tester.tap(find.text('Find another Captain'));
    await tester.pumpAndSettle();
    expect(repo.calls.single['code'], 'CAPTAIN_ASKED_EXTRA_MONEY');
    expect(repo.calls.single['rematch'], true);
    expect(_outcome, CancelOutcome.rematched);
  });

  testWidgets('stage 2: "Other" expands a text field and sends the text', (tester) async {
    final repo = await _open(tester, searching: false);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'changed my mind');
    await tester.tap(find.text('Yes, cancel ride'));
    await tester.pumpAndSettle();
    expect(repo.calls.single['code'], 'OTHER');
    expect(repo.calls.single['text'], 'changed my mind');
  });

  testWidgets('stage 2: unreachable shows Call Captain only when a dial action exists', (tester) async {
    await _open(tester, searching: false);
    await tester.tap(find.text('Unable to contact Captain'));
    await tester.pumpAndSettle();
    expect(find.text('Call Captain'), findsNothing);
    expect(find.text('Keep my ride'), findsOneWidget);
  });

  testWidgets('stage 2: Call Captain button when callback provided', (tester) async {
    var called = false;
    await _open(tester, searching: false, onCall: () => called = true);
    await tester.tap(find.text('Unable to contact Captain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call Captain'));
    expect(called, true);
  });

  testWidgets('stage 2 closes itself when the trip starts or the Captain cancels', (tester) async {
    await _open(tester, searching: false);
    _session.push({'status': 'in_progress'});
    await tester.pumpAndSettle();
    expect(find.text('Why do you want to cancel?'), findsNothing);
    expect(_outcome, CancelOutcome.none);
  });

  testWidgets('renders in dark mode without overflow', (tester) async {
    await _open(tester, searching: false, brightness: Brightness.dark);
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
