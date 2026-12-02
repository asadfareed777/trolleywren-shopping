import 'package:trolleywren/core/domain/catalog_query.dart';
import 'package:trolleywren/core/domain/checkout.dart';
import 'package:trolleywren/core/domain/order.dart';
import 'package:trolleywren/core/domain/pricing.dart';
import 'package:trolleywren/core/domain/product.dart';
import 'package:trolleywren/data/local_store.dart';
import 'package:trolleywren/state/cart_state.dart';
import 'package:trolleywren/state/checkout_state.dart';
import 'package:trolleywren/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('Catalogue providers', () {
    test('visible products follow the query', () async {
      final c = makeContainer();
      await c.read(productsProvider.future);
      expect(c.read(visibleProductsProvider).requireValue, hasLength(14));

      c.read(catalogQueryProvider.notifier).setCategory(ProductCategory.shoes);
      expect(c.read(visibleProductsProvider).requireValue.map((p) => p.id), ['f1', 'f2']);

      c.read(catalogQueryProvider.notifier)
        ..setCategory(null)
        ..setFilters(maxPriceCents: 5000)
        ..setSort(SortOption.priceLow);
      expect(c.read(visibleProductsProvider).requireValue.map((p) => p.id), ['k2', 'x2', 'h1', 'k1']);

      c.read(catalogQueryProvider.notifier).clearFilters();
      expect(c.read(catalogQueryProvider).activeFilterCount, 0);
    });

    test('trending is the five most-reviewed products', () async {
      final c = makeContainer();
      await c.read(productsProvider.future);
      expect(c.read(trendingProvider).map((p) => p.id), ['f1', 'a1', 'b1', 'w1', 'k1']);
    });

    test('product lookup by id', () async {
      final c = makeContainer();
      await c.read(productsProvider.future);
      expect(c.read(productByIdProvider('h2')).requireValue?.name, 'LED Desk Lamp');
      expect(c.read(productByIdProvider('missing')).requireValue, isNull);
    });
  });

  group('CartNotifier', () {
    test('adds, caps and reports totals through the summary provider', () {
      final c = makeContainer();
      final cart = c.read(cartProvider.notifier);
      cart.add(product('a1'), color: product('a1').colors[0]);
      final result = cart.add(product('f1'), color: product('f1').colors[0], size: '42', quantity: 5);
      expect(result.capped, isTrue);
      expect(c.read(cartProvider).itemCount, 3);
      expect(c.read(cartSummaryProvider).subtotalCents, 18900 + 2 * 12900);
    });

    test('promo codes', () {
      final c = makeContainer();
      final cart = c.read(cartProvider.notifier);
      cart.add(product('k2'), color: product('k2').colors[0]);
      expect(cart.applyPromo('WELCOME10').isValid, isFalse);
      expect(c.read(cartProvider).promoCode, isNull);
      expect(cart.applyPromo('shipfree').isValid, isTrue);
      expect(c.read(cartProvider).promoCode, 'SHIPFREE');
      expect(c.read(cartSummaryProvider).shippingCents, 0);
      cart.removePromo();
      expect(c.read(cartSummaryProvider).shippingCents, 499);
    });

    test('the bag and wishlist survive an app restart', () {
      final store = InMemoryStore();
      final first = makeContainer(store: store);
      first.read(cartProvider.notifier).add(product('b1'), color: product('b1').colors[1]);
      first.read(cartProvider.notifier).applyPromo('WELCOME10');
      expect(first.read(wishlistProvider.notifier).toggle('h1'), isTrue);

      final second = makeContainer(store: store);
      final cart = second.read(cartProvider);
      expect(cart.lines.single.variantLabel, 'Forest');
      expect(cart.promoCode, 'WELCOME10');
      expect(second.read(wishlistProvider), {'h1'});
    });

    test('wishlist toggles on and off', () {
      final c = makeContainer();
      final wishlist = c.read(wishlistProvider.notifier);
      expect(wishlist.toggle('a1'), isTrue);
      expect(wishlist.toggle('a1'), isFalse);
      expect(c.read(wishlistProvider), isEmpty);
    });
  });

  group('Checkout', () {
    /// Wireless ANC Headphones + Everyday Running Shoe with WELCOME10 applied ($309.10).
    ProviderContainer fill() {
      final c = makeContainer();
      final cart = c.read(cartProvider.notifier);
      cart.add(product('a1'), color: product('a1').colors[0]);
      cart.add(product('f1'), color: product('f1').colors[0], size: '42');
      cart.applyPromo('WELCOME10');
      return c;
    }

    test('an invalid address keeps the shopper on step one', () {
      final c = fill();
      final checkout = c.read(checkoutProvider.notifier);
      checkout.updateAddress(Address.empty);
      expect(checkout.submitAddress(), isFalse);
      expect(c.read(checkoutProvider).step, CheckoutStep.address);
      expect(c.read(checkoutProvider).addressErrors, contains('postalCode'));

      checkout.updateAddress(Address.demo);
      expect(c.read(checkoutProvider).addressErrors, isEmpty);
      expect(checkout.submitAddress(), isTrue);
      expect(c.read(checkoutProvider).step, CheckoutStep.delivery);
      expect(checkout.back(), isTrue);
      expect(checkout.back(), isFalse);
    });

    test('a bad card is rejected without creating an order', () async {
      final c = fill();
      final checkout = c.read(checkoutProvider.notifier)
        ..submitAddress()
        ..submitDelivery()
        ..updateCard(const CardForm(number: '4242 4242 4242 4241', expiry: '11/26', cvc: '1', holder: 'A'));
      expect(await checkout.placeOrder(), isNull);
      expect(c.read(checkoutProvider).cardErrors.keys, containsAll(['number', 'expiry', 'cvc', 'holder']));
      expect(c.read(ordersProvider), hasLength(2));
      expect(c.read(cartProvider).isEmpty, isFalse);
    });

    test('placing an order charges the right total, saves the order and empties the bag', () async {
      final c = fill();
      final checkout = c.read(checkoutProvider.notifier);
      expect(checkout.submitAddress(), isTrue);
      checkout.submitDelivery();
      checkout.updateCard(
        const CardForm(number: '4242 4242 4242 4242', expiry: '12/29', cvc: '123', holder: 'Alex Morgan'),
      );

      final order = await checkout.placeOrder();
      expect(order, isNotNull);
      expect(order!.id, 'TW-10483');
      expect(order.summary.totalCents, 30910);
      expect(order.itemCount, 2);
      expect(order.status, OrderStatus.placed);
      expect(order.paymentLabel, 'Card •••• 4242');
      expect(order.deliveryWindow, 'Fri, 4 Dec – Sun, 6 Dec');

      expect(c.read(ordersProvider).first.id, 'TW-10483');
      expect(c.read(ordersProvider.notifier).byId('TW-10483'), isNotNull);
      expect(c.read(cartProvider).isEmpty, isTrue);
      expect(c.read(checkoutProvider).step, CheckoutStep.address);
      expect(c.read(checkoutProvider).card.number, isEmpty);
    });

    test('express delivery is added to the order total', () async {
      final c = fill();
      final checkout = c.read(checkoutProvider.notifier)..submitAddress();
      c.read(deliveryProvider.notifier).select(DeliveryOption.express);
      checkout
        ..submitDelivery()
        ..updateCard(const CardForm(number: '4242424242424242', expiry: '12/29', cvc: '123', holder: 'Alex'));
      final order = await checkout.placeOrder();
      expect(order!.summary.totalCents, 32209);
      expect(order.deliveryWindow, 'Wed, 2 Dec – Thu, 3 Dec');
      expect(c.read(deliveryProvider), DeliveryOption.standard);
    });
  });
}

