import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/cart.dart';
import '../core/domain/checkout.dart';
import '../core/domain/order.dart';
import '../core/domain/pricing.dart';
import '../data/catalog_data.dart';
import 'cart_state.dart';
import 'providers.dart';

enum CheckoutStep {
  address('Address'),
  delivery('Delivery'),
  payment('Payment');

  const CheckoutStep(this.label);
  final String label;
}

class CheckoutState {
  const CheckoutState({
    this.step = CheckoutStep.address,
    this.address = Address.demo,
    this.card = const CardForm(),
    this.addressErrors = const <String, String>{},
    this.cardErrors = const <String, String>{},
    this.placing = false,
  });

  final CheckoutStep step;
  final Address address;
  final CardForm card;
  final Map<String, String> addressErrors;
  final Map<String, String> cardErrors;
  final bool placing;

  CheckoutState copyWith({
    CheckoutStep? step,
    Address? address,
    CardForm? card,
    Map<String, String>? addressErrors,
    Map<String, String>? cardErrors,
    bool? placing,
  }) {
    return CheckoutState(
      step: step ?? this.step,
      address: address ?? this.address,
      card: card ?? this.card,
      addressErrors: addressErrors ?? this.addressErrors,
      cardErrors: cardErrors ?? this.cardErrors,
      placing: placing ?? this.placing,
    );
  }
}

/// Three-step checkout: address → delivery → payment.
class CheckoutNotifier extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  void updateAddress(Address address) {
    state = state.copyWith(address: address, addressErrors: const {});
  }

  /// Validates the address and moves on. Returns false (and shows errors) when invalid.
  bool submitAddress() {
    final errors = state.address.validate();
    state = state.copyWith(
      addressErrors: errors,
      step: errors.isEmpty ? CheckoutStep.delivery : CheckoutStep.address,
    );
    return errors.isEmpty;
  }

  void submitDelivery() => state = state.copyWith(step: CheckoutStep.payment);

  /// Goes back one step. Returns false when already on the first step.
  bool back() {
    if (state.step == CheckoutStep.address) return false;
    state = state.copyWith(step: CheckoutStep.values[state.step.index - 1]);
    return true;
  }

  void updateCard(CardForm card) => state = state.copyWith(card: card, cardErrors: const {});

  /// Validates the card, "charges" it and creates the order. Returns null when the card
  /// is invalid, the bag is empty or an order is already being placed.
  Future<Order?> placeOrder() async {
    if (state.placing) return null;
    final now = ref.read(clockProvider)();
    final errors = state.card.validate(now);
    if (errors.isNotEmpty) {
      state = state.copyWith(cardErrors: errors);
      return null;
    }
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return null;

    final summary = ref.read(cartSummaryProvider);
    state = state.copyWith(placing: true);
    await Future<void>.delayed(ref.read(paymentDelayProvider));

    final order = ref.read(ordersProvider.notifier).add(
          lines: cart.lines,
          summary: summary,
          address: state.address,
          paymentLabel: PaymentValidator.label(state.card.number),
          placedAt: now,
        );
    ref.read(cartProvider.notifier).clear();
    ref.read(deliveryProvider.notifier).select(DeliveryOption.standard);
    // Keep the address for next time; clear card details and return to step one.
    state = CheckoutState(address: state.address);
    return order;
  }
}

final checkoutProvider = NotifierProvider<CheckoutNotifier, CheckoutState>(CheckoutNotifier.new);

/// Order history, newest first. Seeded with two past orders so the screen isn't empty.
class OrdersNotifier extends Notifier<List<Order>> {
  int _nextNumber = 10483;

  @override
  List<Order> build() {
    final now = ref.read(clockProvider)();
    final policy = ref.read(pricingPolicyProvider);
    Order seed(String id, int daysAgo, OrderStatus status, List<CartLine> lines) {
      return Order(
        id: id,
        placedAt: now.subtract(Duration(days: daysAgo)),
        lines: lines,
        summary: policy.summarize(Cart(lines: lines)),
        address: Address.demo,
        paymentLabel: 'Card •••• 4242',
        status: status,
      );
    }

    final byId = {for (final p in kCatalog) p.id: p};
    final watch = byId['w1']!;
    final pack = byId['b1']!;
    final mugs = byId['k2']!;
    return [
      seed('TW-10482', 2, OrderStatus.shipped, [
        CartLine.fromProduct(watch, color: watch.colors[0], size: watch.sizes[0]),
      ]),
      seed('TW-10477', 12, OrderStatus.delivered, [
        CartLine.fromProduct(pack, color: pack.colors[1]),
        CartLine.fromProduct(mugs, color: mugs.colors[0], quantity: 2),
      ]),
    ];
  }

  Order add({
    required List<CartLine> lines,
    required PriceSummary summary,
    required Address address,
    required String paymentLabel,
    required DateTime placedAt,
  }) {
    final order = Order(
      id: 'TW-${_nextNumber++}',
      placedAt: placedAt,
      lines: lines,
      summary: summary,
      address: address,
      paymentLabel: paymentLabel,
      status: OrderStatus.placed,
    );
    state = [order, ...state];
    return order;
  }

  Order? byId(String id) {
    for (final o in state) {
      if (o.id == id) return o;
    }
    return null;
  }
}

final ordersProvider = NotifierProvider<OrdersNotifier, List<Order>>(OrdersNotifier.new);
