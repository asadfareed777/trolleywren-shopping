import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/cart.dart';
import '../core/domain/pricing.dart';
import '../core/domain/product.dart';
import 'providers.dart';

/// The shopping bag. Every change is saved, so the bag survives app restarts.
class CartNotifier extends Notifier<Cart> {
  static const storageKey = 'trolleywren.cart.v1';

  @override
  Cart build() {
    final saved = ref.read(localStoreProvider).read(storageKey);
    return saved == null ? const Cart() : Cart.decode(saved);
  }

  void _save(Cart cart) {
    state = cart;
    unawaited(ref.read(localStoreProvider).write(storageKey, cart.encode()));
  }

  AddResult add(Product product, {required ProductColor color, String? size, int quantity = 1}) {
    final result = state.add(CartLine.fromProduct(product, color: color, size: size, quantity: quantity));
    _save(result.cart);
    return result;
  }

  void setQuantity(String key, int quantity) => _save(state.setQuantity(key, quantity));

  void remove(String key) => _save(state.remove(key));

  PromoCheck applyPromo(String code) {
    final check = ref.read(pricingPolicyProvider).checkPromo(code, state.subtotalCents);
    final promo = check.promo;
    if (promo != null) _save(state.copyWith(promoCode: () => promo.code));
    return check;
  }

  void removePromo() => _save(state.copyWith(promoCode: () => null));

  void clear() => _save(const Cart());
}

final cartProvider = NotifierProvider<CartNotifier, Cart>(CartNotifier.new);

/// Delivery speed picked at checkout. The bag shows standard shipping until it is changed.
class DeliveryNotifier extends Notifier<DeliveryOption> {
  @override
  DeliveryOption build() => DeliveryOption.standard;

  void select(DeliveryOption option) => state = option;
}

final deliveryProvider = NotifierProvider<DeliveryNotifier, DeliveryOption>(DeliveryNotifier.new);

/// Every total in the UI comes from here.
final cartSummaryProvider = Provider<PriceSummary>((ref) {
  return ref.watch(pricingPolicyProvider).summarize(
        ref.watch(cartProvider),
        delivery: ref.watch(deliveryProvider),
      );
});

/// Saved product ids, persisted like the bag.
class WishlistNotifier extends Notifier<Set<String>> {
  static const storageKey = 'trolleywren.wishlist.v1';

  @override
  Set<String> build() {
    final saved = ref.read(localStoreProvider).read(storageKey);
    if (saved == null) return <String>{};
    try {
      return (jsonDecode(saved) as List<dynamic>).cast<String>().toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Returns true when the product is now saved.
  bool toggle(String productId) {
    final next = {...state};
    final saved = next.add(productId);
    if (!saved) next.remove(productId);
    state = next;
    unawaited(ref.read(localStoreProvider).write(storageKey, jsonEncode(next.toList())));
    return saved;
  }
}

final wishlistProvider = NotifierProvider<WishlistNotifier, Set<String>>(WishlistNotifier.new);
