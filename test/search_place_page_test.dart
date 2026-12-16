import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/booking/presentation/search_place_page.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/places/domain/place_query.dart';
import 'package:customer/l10n/app_localizations.dart';

class _FakeBootstrap extends BootstrapController {
  _FakeBootstrap(super.ref);

  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.safeDefaults());
  }
}

class _DeniedLocation extends LocationService {
  const _DeniedLocation();
  @override
  Future<LocationResult> current({bool request = true}) async => const LocationDenied();
}

class _FakePlaces extends PlacesRepository {
  _FakePlaces() : super(Dio());
  final queries = <String>[];
  final tokens = <String>{};

  @override
  Future<List<PlaceSuggestion>> autocomplete({
    required String query,
    required String sessionToken,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    queries.add(query);
    tokens.add(sessionToken);
    return const [
      PlaceSuggestion(
        source: SuggestionSource.landmark,
        mainText: 'Kazipet Junction',
        secondaryText: 'Kazipet, Hanamkonda',
        lat: 17.9757,
        lng: 79.5133,
      ),
    ];
  }

  @override
  Future<MyPlaces> mine() async => const MyPlaces(
        recents: [PlacePoint(name: 'MGM Hospital', address: 'Warangal', lat: 17.97, lng: 79.59)],
      );
}

void main() {
  testWidgets('search: free sources first, debounced landmark search, picks drop', (tester) async {
    final places = _FakePlaces();
    final container = ProviderContainer(overrides: [
      bootstrapProvider.overrideWith((ref) => _FakeBootstrap(ref)),
      locationServiceProvider.overrideWithValue(const _DeniedLocation()),
      placesRepositoryProvider.overrideWithValue(places),
    ]);
    addTearDown(container.dispose);
    container.read(bookingDraftProvider.notifier).start(serviceType: 'bike', serviceName: 'Bike Ride');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: PrilaTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SearchPlacePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Free sources visible without typing; location denied explains what to do.
    expect(find.text('Set on map'), findsOneWidget);
    expect(find.text('MGM Hospital'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);

    // Below the minimum characters → no server call.
    final drop = find.byType(TextField).last;
    await tester.enterText(drop, 'ka');
    await tester.pump(const Duration(milliseconds: 600));
    expect(places.queries, isEmpty);

    // Debounced: fast typing produces one request.
    await tester.enterText(drop, 'kaz');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(drop, 'kazi');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(places.queries, ['kazi']);
    expect(find.text('Kazipet Junction'), findsOneWidget);

    // Landmark carries coordinates → chosen without a Place Details call.
    await tester.tap(find.text('Kazipet Junction'));
    await tester.pumpAndSettle();
    final draft = container.read(bookingDraftProvider);
    expect(draft.drop?.name, 'Kazipet Junction');
    expect(draft.drop?.lat, 17.9757);
  });

  _searchTests();
}

class _ScriptedPlaces extends _FakePlaces {
  _ScriptedPlaces(this.answer);
  final List<PlaceSuggestion> Function(String query) answer;

  @override
  Future<List<PlaceSuggestion>> autocomplete({
    required String query,
    required String sessionToken,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    queries.add(query);
    return answer(query);
  }
}

const _hit = PlaceSuggestion(
  source: SuggestionSource.landmark,
  mainText: 'Cyber Towers',
  secondaryText: 'HITEC City, Hyderabad',
  lat: 17.45,
  lng: 78.38,
);

Future<void> _openSearch(WidgetTester tester, PlacesRepository places) async {
  final container = ProviderContainer(overrides: [
    bootstrapProvider.overrideWith((ref) => _FakeBootstrap(ref)),
    locationServiceProvider.overrideWithValue(const _DeniedLocation()),
    placesRepositoryProvider.overrideWithValue(places),
  ]);
  addTearDown(container.dispose);
  container.read(bookingDraftProvider.notifier).start(serviceType: 'bike', serviceName: 'Bike Ride');
  Widget app() => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: PrilaTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SearchPlacePage(),
        ),
      );
  await tester.pumpWidget(app());
  await tester.pumpAndSettle();
}

void _searchTests() {
  testWidgets('identical text / rebuilds keep predictions and never flash Recent places', (tester) async {
    final places = _ScriptedPlaces((_) => const [_hit]);
    await _openSearch(tester, places);
    final drop = find.byType(TextField).last;

    await tester.enterText(drop, 'Cyber Towers');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.text('Cyber Towers'), findsWidgets);
    expect(find.text('HITEC City, Hyderabad'), findsOneWidget);
    expect(places.queries.length, 1);

    // Same text again + a rebuild: no new request, rows stay, no Recent places.
    await tester.enterText(drop, 'Cyber Towers');
    await tester.pump();
    expect(find.text('HITEC City, Hyderabad'), findsOneWidget);
    expect(find.text('Recent places'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(places.queries.length, 1);
    expect(find.text('HITEC City, Hyderabad'), findsOneWidget);
    expect(find.text('Recent places'), findsNothing);
  });

  testWidgets('non-empty search with 0 results shows the empty state, not Recent places', (tester) async {
    final places = _ScriptedPlaces((_) => const []);
    await _openSearch(tester, places);
    expect(find.text('Recent places'), findsOneWidget); // empty input → recents

    await tester.enterText(find.byType(TextField).last, 'zzzz nowhere');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('Recent places'), findsNothing);
    expect(find.textContaining('No matching places found'), findsOneWidget);
  });

  testWidgets('punctuated query is normalised for the geocoder, raw text stays in the field', (tester) async {
    final places = _ScriptedPlaces((_) => const [_hit]);
    await _openSearch(tester, places);

    await tester.enterText(find.byType(TextField).last, 'Cyber Towers - HITEC City');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(places.queries, ['Cyber Towers HITEC City']);
    expect(find.text('Cyber Towers - HITEC City'), findsOneWidget);
  });

  testWidgets('long comma address with 0 results retries once with the first two segments', (tester) async {
    final places = _ScriptedPlaces((q) => q == 'Cyber Towers HITEC City Madhapur' ? const [_hit] : const []);
    await _openSearch(tester, places);

    await tester.enterText(find.byType(TextField).last, 'Cyber Towers - HITEC City, Madhapur, Hyderabad 500081');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(places.queries, [
      'Cyber Towers HITEC City, Madhapur, Hyderabad 500081',
      'Cyber Towers HITEC City Madhapur',
    ]);
    expect(find.textContaining('No matching places found'), findsNothing);
    expect(find.text('HITEC City, Hyderabad'), findsOneWidget);
  });

  test('PlaceQuery.normalize / fallback', () {
    expect(PlaceQuery.normalize('Cyber Towers - HITEC City'), 'Cyber Towers HITEC City');
    expect(PlaceQuery.normalize('A–B/C   D'), 'A B C D');
    expect(PlaceQuery.fallback('A, B'), isNull);
    expect(PlaceQuery.fallback('Cyber Towers - HITEC, Madhapur, Hyd'), 'Cyber Towers HITEC Madhapur');
  });
}
