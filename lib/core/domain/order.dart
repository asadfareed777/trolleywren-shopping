import 'cart.dart';
import 'checkout.dart';
import 'pricing.dart';

enum OrderStatus {
  placed('Order placed', 'We’ve received your order'),
  packed('Packed', 'Your items are packed and ready'),
  shipped('Shipped', 'On its way with our courier'),
  outForDelivery('Out for delivery', 'Arriving today'),
  delivered('Delivered', 'Enjoy your new things!');

  const OrderStatus(this.label, this.detail);
  final String label;
  final String detail;
}

class Order {
  const Order({
    required this.id,
    required this.placedAt,
    required this.lines,
    required this.summary,
    required this.address,
    required this.paymentLabel,
    required this.status,
  });

  final String id;
  final DateTime placedAt;
  final List<CartLine> lines;
  final PriceSummary summary;
  final Address address;
  final String paymentLabel;
  final OrderStatus status;

  DeliveryOption get delivery => summary.delivery;
  int get itemCount => lines.fold<int>(0, (sum, l) => sum + l.quantity);

  /// 0.0 (just placed) → 1.0 (delivered).
  double get progress => status.index / (OrderStatus.values.length - 1);

  String get deliveryWindow => delivery.window(placedAt);
}
