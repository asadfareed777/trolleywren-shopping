import 'dart:convert';
import 'dart:math' as math;

import 'product.dart';

/// One variant in the bag. Price and display details are captured when it is added,
/// so the bag (and its saved copy) stays readable even if the catalogue changes.
class CartLine {
  const CartLine({
    required this.productId,
    required this.name,
    required this.brand,
    required this.emoji,
    required this.colorName,
    required this.colorArgb,
    this.size,
    required this.unitCents,
    required this.quantity,
    required this.maxQuantity,
  });

  factory CartLine.fromProduct(Product p, {required ProductColor color, String? size, int quantity = 1}) {
    return CartLine(
      productId: p.id,
      name: p.name,
      brand: p.brand,
      emoji: p.emoji,
      colorName: color.name,
      colorArgb: color.argb,
      size: size,
      unitCents: p.priceCents,
      quantity: quantity,
      maxQuantity: p.maxPerOrder,
    );
  }

  factory CartLine.fromJson(Map<String, dynamic> json) {
    return CartLine(
      productId: json['productId'] as String,
      name: json['name'] as String,
      brand: json['brand'] as String,
      emoji: json['emoji'] as String,
      colorName: json['colorName'] as String,
      colorArgb: (json['colorArgb'] as num).toInt(),
      size: json['size'] as String?,
      unitCents: (json['unitCents'] as num).toInt(),
      quantity: (json['quantity'] as num).toInt(),
      maxQuantity: (json['maxQuantity'] as num).toInt(),
    );
  }

  final String productId;
  final String name;
  final String brand;
  final String emoji;
  final String colorName;
  final int colorArgb;
  final String? size;
  final int unitCents;
  final int quantity;
  final int maxQuantity;

  String get key => '$productId|$colorName|${size ?? ''}';
  String get variantLabel => size == null ? colorName : '$colorName · $size';
  int get totalCents => unitCents * quantity;

  CartLine withQuantity(int quantity) => CartLine(
        productId: productId,
        name: name,
        brand: brand,
        emoji: emoji,
        colorName: colorName,
        colorArgb: colorArgb,
        size: size,
        unitCents: unitCents,
        quantity: quantity,
        maxQuantity: maxQuantity,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': name,
        'brand': brand,
        'emoji': emoji,
        'colorName': colorName,
        'colorArgb': colorArgb,
        'size': size,
        'unitCents': unitCents,
        'quantity': quantity,
        'maxQuantity': maxQuantity,
      };
}

/// What happened when something was added to the bag.
class AddResult {
  const AddResult(this.cart, {required this.quantityInBag, required this.capped});
  final Cart cart;
  final int quantityInBag;

  /// True when the per-order limit stopped some of the quantity from being added.
  final bool capped;
}

/// Immutable bag. All mutations return a new [Cart].
class Cart {
  const Cart({this.lines = const <CartLine>[], this.promoCode});

  final List<CartLine> lines;
  final String? promoCode;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.fold<int>(0, (sum, l) => sum + l.quantity);
  int get subtotalCents => lines.fold<int>(0, (sum, l) => sum + l.totalCents);

  int quantityOf(String key) {
    for (final l in lines) {
      if (l.key == key) return l.quantity;
    }
    return 0;
  }

  /// Adds [line], merging with the same variant and capping at its per-order limit.
  AddResult add(CartLine line) {
    final existing = quantityOf(line.key);
    final wanted = existing + line.quantity;
    final quantity = math.min(wanted, line.maxQuantity);
    final updated = line.withQuantity(quantity);
    final next = existing == 0
        ? [...lines, updated]
        : [for (final l in lines) l.key == line.key ? updated : l];
    return AddResult(copyWith(lines: next), quantityInBag: quantity, capped: wanted > line.maxQuantity);
  }

  /// Sets a line's quantity, clamped to 1..max. Zero or less removes the line.
  Cart setQuantity(String key, int quantity) {
    if (quantity <= 0) return remove(key);
    return copyWith(lines: [
      for (final l in lines) l.key == key ? l.withQuantity(math.min(quantity, l.maxQuantity)) : l,
    ]);
  }

  Cart remove(String key) => copyWith(lines: lines.where((l) => l.key != key).toList());

  Cart copyWith({List<CartLine>? lines, String? Function()? promoCode}) {
    return Cart(lines: lines ?? this.lines, promoCode: promoCode != null ? promoCode() : this.promoCode);
  }

  String encode() => jsonEncode({
        'promoCode': promoCode,
        'lines': [for (final l in lines) l.toJson()],
      });

  /// Restores a saved bag. Corrupt or outdated data gives an empty bag instead of a crash.
  static Cart decode(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final lines = (json['lines'] as List<dynamic>)
          .map((e) => CartLine.fromJson(e as Map<String, dynamic>))
          .toList();
      return Cart(lines: lines, promoCode: json['promoCode'] as String?);
    } catch (_) {
      return const Cart();
    }
  }
}
