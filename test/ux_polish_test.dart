import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/account/presentation/saved_places_page.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {ThemeData? theme, Locale locale = const Locale('en'), List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: theme ?? PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );

void main() {
  group('dark theme contrast', () {
    final dark = PrilaTheme.dark();
    final c = PrilaColors.dark;

    test('switch: off thumb is light on the track, not dark on dark', () {
      final thumb = dark.switchTheme.thumbColor!.resolve({});
      final track = dark.switchTheme.trackColor!.resolve({});
      expect(thumb, c.textMuted);
      expect(thumb!.computeLuminance(), greaterThan(track!.computeLuminance() + 0.2));
    });

    test('inputs and unselected chips get a visible outline; disabled buttons stay readable', () {
      expect((dark.inputDecorationTheme.enabledBorder as OutlineInputBorder).borderSide.color, c.borderStrong);
      expect(dark.chipTheme.side!.color, c.borderStrong);
      final disabled = dark.filledButtonTheme.style!;
      expect(disabled.backgroundColor, isNotNull);
      // Light mode keeps its existing look.
      expect((PrilaTheme.light().inputDecorationTheme.enabledBorder as OutlineInputBorder).borderSide.color, PrilaColors.light.bgSecondary);
    });
  });

  testWidgets('destructive button: outlined red when pressable, neutral when disabled (dark too)', (tester) async {
    for (final theme in [PrilaTheme.light(), PrilaTheme.dark()]) {
      await tester.pumpWidget(_host(
        Column(children: [
          PrilaButton(label: 'Go', kind: PrilaButtonKind.destructive, onPressed: () {}),
          const PrilaButton(label: 'Off', kind: PrilaButtonKind.destructive, onPressed: null),
        ]),
        theme: theme,
      ));
      await tester.pumpAndSettle(); // let the theme cross-fade finish
      final c = theme.extension<PrilaColors>()!;
      Border? borderOf(String label) {
        final ink = tester.widget<Ink>(find.ancestor(of: find.text(label), matching: find.byType(Ink)).first);
        return (ink.decoration as BoxDecoration).border as Border?;
      }

      expect(borderOf('Go')!.top.color, c.dropRed);
      expect(borderOf('Off'), isNull);
    }
  });

  group('saved places empty state', () {
    testWidgets('offers Add Home and Add Work (en + te)', (tester) async {
      for (final (locale, home, work) in [
        (const Locale('en'), 'Add Home', 'Add Work'),
        (const Locale('te'), 'ఇల్లు జోడించండి', 'ఆఫీసు జోడించండి'),
      ]) {
        await tester.pumpWidget(_host(
          const SavedPlacesPage(),
          locale: locale,
          overrides: [myPlacesProvider.overrideWith((ref) async => const MyPlaces())],
        ));
        await tester.pumpAndSettle();
        expect(find.text(home), findsOneWidget);
        expect(find.text(work), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
