import 'package:trolleywren/core/domain/cart.dart';
import 'package:trolleywren/core/domain/catalog_query.dart';
import 'package:trolleywren/core/domain/pricing.dart';
import 'package:trolleywren/core/domain/product.dart';
import 'package:trolleywren/core/money.dart';
import 'package:trolleywren/data/catalog_data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

List<String> ids(List<Product> products) => products.map((p) => p.id).toList();

void main() {
  group('Money', () {
    test('formats cents with grouping and sign', () {
      expect(0.money, r'$0.00');
      expect(5.money, r'$0.05');
      expect(318010.money, r'$3,180.10');
      expect((-3180).money, r'-$31.80');
      expect(100000000.money, r'$1,000,000.00');
    });

    test('percentOf rounds half away from zero', () {
      expect(percentOf(28620, 8), 2290); // 2289.6
      expect(percentOf(2800, 8), 224);
      expect(percentOf(5, 10), 1); // 0.5
    });

    test('shortDate', () {
      expect(shortDate(fixedNow), 'Tue, 1 Dec');
    });
  });

  group('Product', () {
    test('sale maths', () {
      expect(product('a1').onSale, isTrue);
      expect(product('a1').discountPercent, 17);
      expect(product('f1').discountPercent, 19);
      expect(product('b1').onSale, isFalse);
      expect(product('b1').discountPercent, 0);
    });

    test('variant availability', () {
      final runner = product('f1');
      expect(runner.isAvailable('Lime', '44'), isFalse);
      expect(runner.isAvailable('Lime', '43'), isTrue);
      expect(runner.firstAvailableSize('Ink'), '41');
      expect(runner.firstAvailableSize('Lime'), '40');
      expect(product('a1').firstAvailableSize('Midnight'), isNull);
    });

    test('catalogue ids are unique and histograms add up', () {
      expect(kCatalog.map((p) => p.id).toSet().length, kCatalog.length);
      for (final p in kCatalog) {
        expect(p.ratingHistogram.fold<int>(0, (a, b) => a + b), p.reviewCount, reason: p.id);
      }
    });
  });

  group('CatalogQuery', () {
    test('featured keeps catalogue order', () {
      expect(ids(const CatalogQuery().apply(kCatalog)), ids(kCatalog));
    });

    test('search matches every word across name, brand and category', () {
      expect(ids(const CatalogQuery(text: 'sound').apply(kCatalog)), ['a1', 'a2']);
      expect(ids(const CatalogQuery(text: '  RUN act ').apply(kCatalog)), ['f1']);
      expect(ids(const CatalogQuery(text: 'kitchen').apply(kCatalog)), ['k1', 'k2']);
      expect(const CatalogQuery(text: 'spaceship').apply(kCatalog), isEmpty);
    });

    test('category, price, rating and sale filters', () {
      expect(ids(const CatalogQuery(category: ProductCategory.shoes).apply(kCatalog)), ['f1', 'f2']);
      expect(ids(const CatalogQuery(maxPriceCents: 5000).apply(kCatalog)), ['k1', 'h1', 'k2', 'x2']);
      expect(ids(const CatalogQuery(minRating: 4.8).apply(kCatalog)), ['a1', 'b1', 'k1', 'h1']);
      expect(ids(const CatalogQuery(onSaleOnly: true).apply(kCatalog)), ['a1', 'f1', 'k1', 'x1', 'b2']);
      expect(
        ids(const CatalogQuery(category: ProductCategory.audio, maxPriceCents: 10000).apply(kCatalog)),
        ['a2'],
      );
    });

    test('sorting', () {
      final low = const CatalogQuery(sort: SortOption.priceLow).apply(kCatalog);
      expect(ids(low).take(3), ['k2', 'x2', 'h1']);
      expect(const CatalogQuery(sort: SortOption.priceHigh).apply(kCatalog).first.id, 'w2');
      expect(ids(const CatalogQuery(sort: SortOption.rating).apply(kCatalog)).take(4), ['h1', 'a1', 'b1', 'k1']);
      expect(ids(const CatalogQuery(sort: SortOption.newest).apply(kCatalog)).take(3), ['w2', 'a2', 'h1']);
    });

    test('filter count and narrowing', () {
      expect(const CatalogQuery().isNarrowed, isFalse);
      expect(const CatalogQuery(text: ' ').isNarrowed, isFalse);
      expect(const CatalogQuery(text: 'lamp').isNarrowed, isTrue);
      const q = CatalogQuery(maxPriceCents: 5000, minRating: 4, onSaleOnly: true);
      expect(q.activeFilterCount, 3);
      expect(q.copyWith(maxPriceCents: () => null).activeFilterCount, 2);
      expect(q.copyWith(category: () => ProductCategory.home).category, ProductCategory.home);
    });
  });

  group('Cart', () {
    test('adding the same variant merges, other variants get their own line', () {
      var cart = const Cart();
      cart = cart.add(line('f1', size: '42')).cart;
      cart = cart.add(line('f1', size: '42')).cart;
      cart = cart.add(line('f1', size: '43')).cart;
      expect(cart.lines, hasLength(2));
      expect(cart.lines.first.quantity, 2);
      expect(cart.itemCount, 3);
      expect(cart.subtotalCents, 3 * 12900);
    });

    test('quantity is capped at the per-order limit', () {
      final first = const Cart().add(line('f1', size: '42', quantity: 2));
      expect(first.capped, isFalse);
      final second = first.cart.add(line('f1', size: '42'));
      expect(second.capped, isTrue);
      expect(second.quantityInBag, 2);
      expect(second.cart.setQuantity(second.cart.lines.first.key, 9).lines.first.quantity, 2);
    });

    test('setting quantity to zero removes the line', () {
      final cart = const Cart().add(line('a1')).cart;
      expect(cart.setQuantity(cart.lines.first.key, 0).isEmpty, isTrue);
    });

    test('variant label', () {
      expect(line('f1', color: 2, size: '41').variantLabel, 'Ink · 41');
      expect(line('a1', color: 1).variantLabel, 'Sand');
    });

    test('encode/decode round trip, corrupt data gives an empty bag', () {
      final cart = const Cart(promoCode: 'WELCOME10').add(line('a1')).cart.add(line('f1', size: '42')).cart;
      final restored = Cart.decode(cart.encode());
      expect(restored.promoCode, 'WELCOME10');
      expect(restored.lines.map((l) => l.key), cart.lines.map((l) => l.key));
      expect(restored.subtotalCents, cart.subtotalCents);
      expect(Cart.decode('{not json').isEmpty, isTrue);
      expect(Cart.decode('{"lines": [{"productId": 1}]}').isEmpty, isTrue);
    });
  });

  group('PricingPolicy', () {
    const policy = PricingPolicy();
    final bigCart = const Cart().add(line('a1')).cart.add(line('f1', size: '42')).cart; // $318.00
    final smallCart = const Cart().add(line('k2')).cart; // $28.00

    test('free standard shipping over \$75, tax on the subtotal', () {
      final s = policy.summarize(bigCart);
      expect(s.subtotalCents, 31800);
      expect(s.shippingCents, 0);
      expect(s.taxCents, 2544);
      expect(s.totalCents, 34344);
      expect(s.qualifiesForFreeShipping, isTrue);
      expect(s.freeShippingProgress, 1.0);
    });

    test('small orders pay shipping and show how far from free shipping they are', () {
      final s = policy.summarize(smallCart);
      expect(s.shippingCents, 499);
      expect(s.taxCents, 224);
      expect(s.totalCents, 3523);
      expect(s.amountToFreeShippingCents, 4700);
      expect(s.freeShippingProgress, closeTo(0.3733, 0.001));
    });

    test('express is never free', () {
      expect(policy.summarize(bigCart, delivery: DeliveryOption.express).shippingCents, 1299);
    });

    test('WELCOME10 takes 10% off before tax', () {
      final s = policy.summarize(bigCart.copyWith(promoCode: () => 'WELCOME10'));
      expect(s.discountCents, 3180);
      expect(s.taxCents, 2290);
      expect(s.totalCents, 30910);
      expect(policy.summarize(bigCart.copyWith(promoCode: () => 'WELCOME10'), delivery: DeliveryOption.express).totalCents,
          32209);
    });

    test('SAVE15 and SHIPFREE', () {
      expect(policy.summarize(bigCart.copyWith(promoCode: () => 'SAVE15')).totalCents, 32724);
      final s = policy.summarize(smallCart.copyWith(promoCode: () => 'SHIPFREE'));
      expect(s.shippingCents, 0);
      expect(s.discountCents, 0);
    });

    test('promo validation', () {
      expect(policy.checkPromo(' welcome10 ', 31800).promo?.code, 'WELCOME10');
      expect(policy.checkPromo('', 31800).error, 'Enter a promo code');
      expect(policy.checkPromo('nope', 31800).error, 'NOPE isn’t a valid code');
      expect(policy.checkPromo('WELCOME10', 2800).error, r'Add $2.00 more to use WELCOME10');
      expect(policy.checkPromo('SAVE15', 9999).isValid, isFalse);
    });

    test('a saved code that no longer qualifies stops discounting', () {
      final s = policy.summarize(smallCart.copyWith(promoCode: () => 'WELCOME10'));
      expect(s.promo, isNull);
      expect(s.promoError, isNotNull);
      expect(s.discountCents, 0);
    });

    test('a discount can never exceed the subtotal', () {
      const generous = PricingPolicy(promos: [Promo(code: 'BIG', description: '', amountOffCents: 5000)]);
      final s = generous.summarize(smallCart.copyWith(promoCode: () => 'BIG'));
      expect(s.discountCents, 2800);
      expect(s.taxCents, 0);
      expect(s.totalCents, 499);
    });

    test('an empty bag costs nothing', () {
      final s = policy.summarize(const Cart());
      expect(s.shippingCents, 0);
      expect(s.totalCents, 0);
    });

    test('delivery window', () {
      expect(DeliveryOption.standard.window(fixedNow), 'Fri, 4 Dec – Sun, 6 Dec');
      expect(DeliveryOption.express.window(fixedNow), 'Wed, 2 Dec – Thu, 3 Dec');
    });
  });
}
