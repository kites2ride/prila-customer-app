import 'package:customer/core/network/connectivity_status.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/offline_banner.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _textKey = ValueKey('offline-banner-text');

Widget _app({
  required bool? offline,
  ThemeMode mode = ThemeMode.light,
  Locale locale = const Locale('en'),
  ProviderContainer? container,
}) {
  final app = MaterialApp(
    theme: PrilaTheme.light(),
    darkTheme: PrilaTheme.dark(),
    themeMode: mode,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => OfflineBannerHost(child: child!),
    home: const Scaffold(
      body: SafeArea(child: Text('screen', key: ValueKey('screen'))),
    ),
  );
  if (container != null) return UncontrolledProviderScope(container: container, child: app);
  return ProviderScope(
    overrides: [if (offline != null) offlineProvider.overrideWith(() => FixedOffline(offline))],
    child: app,
  );
}

void main() {
  testWidgets('hidden when online', (tester) async {
    await tester.pumpWidget(_app(offline: false));
    await tester.pumpAndSettle();
    expect(find.byKey(_textKey), findsNothing);
    expect(find.byKey(const ValueKey('screen')), findsOneWidget);
  });

  testWidgets('defaults to online without platform channels', (tester) async {
    await tester.pumpWidget(_app(offline: null));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(_textKey), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('shows when offline ($mode)', (tester) async {
      await tester.pumpWidget(_app(offline: true, mode: mode));
      await tester.pumpAndSettle();
      expect(find.byKey(_textKey), findsOneWidget);
      expect(find.text('No internet connection'), findsOneWidget);
      // The screen sits below the strip, not under it.
      final strip = tester.getBottomLeft(find.byType(OfflineStrip)).dy;
      final screen = tester.getTopLeft(find.byKey(const ValueKey('screen'))).dy;
      expect(screen, greaterThanOrEqualTo(strip));
    });
  }

  testWidgets('toggles in and out with Dio reachability', (tester) async {
    final container = ProviderContainer(overrides: [offlineProvider.overrideWith(OfflineNotifier.new)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(offline: null, container: container));
    await tester.pumpAndSettle();
    expect(find.byKey(_textKey), findsNothing);

    container.read(offlineProvider.notifier).markUnreachable();
    await tester.pumpAndSettle();
    expect(find.byKey(_textKey), findsOneWidget);

    container.read(offlineProvider.notifier).markReachable();
    await tester.pumpAndSettle();
    expect(find.byKey(_textKey), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Telugu fits at 360dp with large text ($mode)', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(offline: true, mode: mode, locale: const Locale('te')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('ఇంటర్నెట్ కనెక్షన్ లేదు'), findsOneWidget);
      final text = tester.renderObject<RenderParagraph>(find.byKey(_textKey));
      expect(text.didExceedMaxLines, isFalse);
    });
  }
}
