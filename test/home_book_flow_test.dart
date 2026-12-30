import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/service_config.dart';
import 'package:customer/features/home/presentation/book_flow.dart';

HomeService _svc({bool comingSoon = false}) => HomeService(
  tile: const ServiceTile(type: 'bike', name: 'Bike', order: 1),
  comingSoon: comingSoon,
);

void main() {
  late Completer<HomeService?> pending;
  late List<HomeService> sheets;
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester) async {
    pending = Completer<HomeService?>();
    sheets = [];
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => openSearchThenVerify(
                  router: GoRouter.of(context),
                  location: '/book',
                  fresh: () => pending.future,
                  isActive: () => true,
                  onComingSoon: sheets.add,
                ),
                child: const Text('Where to?'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/book',
          builder: (_, _) => const Scaffold(body: Text('SEARCH PAGE')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  testWidgets('tap opens /book at once, without waiting for the freshness check', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Where to?'));
    await tester.pumpAndSettle();
    // The check is still in flight, yet the search page is already up.
    expect(pending.isCompleted, isFalse);
    expect(find.text('SEARCH PAGE'), findsOneWidget);

    pending.complete(_svc());
    await tester.pumpAndSettle();
    expect(find.text('SEARCH PAGE'), findsOneWidget);
    expect(sheets, isEmpty);
  });

  testWidgets('service turned Coming Soon meanwhile: search closes and the sheet is shown', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Where to?'));
    await tester.pumpAndSettle();
    expect(find.text('SEARCH PAGE'), findsOneWidget);

    pending.complete(_svc(comingSoon: true));
    await tester.pumpAndSettle();
    expect(find.text('SEARCH PAGE'), findsNothing);
    expect(find.text('Where to?'), findsOneWidget);
    expect(sheets, hasLength(1));
  });

  testWidgets('service hidden meanwhile: search closes, no sheet', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Where to?'));
    await tester.pumpAndSettle();

    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('SEARCH PAGE'), findsNothing);
    expect(sheets, isEmpty);
  });

  testWidgets('rider already left the search page: nothing is popped', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Where to?'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Where to?'), findsOneWidget);

    pending.complete(_svc(comingSoon: true));
    await tester.pumpAndSettle();
    expect(find.text('Where to?'), findsOneWidget);
    expect(sheets, isEmpty);
  });
}
