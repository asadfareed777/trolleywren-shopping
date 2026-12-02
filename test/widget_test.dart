import 'package:trolleywren/app.dart';
import 'package:trolleywren/core/domain/cart.dart';
import 'package:trolleywren/data/local_store.dart';
import 'package:trolleywren/state/cart_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<void> pumpApp(WidgetTester tester, {LocalStore? store}) async {
  // A typical phone (390 × 844 logical pixels).
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(overrides: testOverrides(store: store), child: const TrolleywrenApp()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shop → product → add to bag updates the bag badge', (tester) async {
    await pumpApp(tester);
    expect(find.text('Find your next favourite'), findsOneWidget);
    expect(find.text('Trending now'), findsOneWidget);

    final tile = find.byKey(const ValueKey('tile-a1'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.text('Wireless ANC Headphones'), findsOneWidget);
    expect(find.text('Add to bag'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-to-bag')));
    await tester.pump();
    expect(find.text('Added · View bag'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('back')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byKey(const ValueKey('bag-badge')), matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('search narrows the grid and hides the home extras', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField).first, 'active');
    await tester.pumpAndSettle();
    expect(find.text('2 results'), findsOneWidget);
    expect(find.text('Trending now'), findsNothing);
    expect(find.byKey(const ValueKey('tile-f1')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-f2')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-a1')), findsNothing);
  });

  testWidgets('the saved bag is restored with its promo and totals', (tester) async {
    final cart = const Cart(promoCode: 'WELCOME10').add(line('a1')).cart.add(line('f1', size: '42')).cart;
    final store = InMemoryStore({CartNotifier.storageKey: cart.encode()});
    await pumpApp(tester, store: store);

    await tester.tap(find.byKey(const ValueKey('bag-badge')));
    await tester.pumpAndSettle();
    expect(find.text('My bag (2)'), findsOneWidget);
    expect(find.text('WELCOME10'), findsOneWidget);
    expect(find.text(r'$309.10'), findsOneWidget);
    expect(find.text(r'Checkout · $309.10'), findsOneWidget);
  });
}
