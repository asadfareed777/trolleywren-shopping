enum ProductCategory {
  audio('Audio', '🎧'),
  wearables('Wearables', '⌚'),
  shoes('Shoes', '👟'),
  bags('Bags', '🎒'),
  home('Home', '🛋️'),
  kitchen('Kitchen', '☕'),
  accessories('Accessories', '🕶️');

  const ProductCategory(this.label, this.emoji);
  final String label;
  final String emoji;
}

class ProductColor {
  const ProductColor(this.name, this.argb);
  final String name;
  final int argb;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.emoji,
    required this.priceCents,
    this.compareAtCents,
    required this.rating,
    required this.reviewCount,
    required this.ratingHistogram,
    required this.newness,
    this.tag,
    required this.maxPerOrder,
    required this.colors,
    this.sizes = const <String>[],
    this.unavailable = const <String>{},
    required this.description,
    this.highlights = const <String>[],
  });

  final String id;
  final String name;
  final String brand;
  final ProductCategory category;
  final String emoji;
  final int priceCents;
  final int? compareAtCents;
  final double rating;
  final int reviewCount;

  /// Review counts for 5★, 4★, 3★, 2★ and 1★.
  final List<int> ratingHistogram;

  /// Higher means more recently added.
  final int newness;
  final String? tag;
  final int maxPerOrder;
  final List<ProductColor> colors;
  final List<String> sizes;

  /// Variant keys (see [variantKey]) that are sold out.
  final Set<String> unavailable;
  final String description;
  final List<String> highlights;

  bool get onSale {
    final compare = compareAtCents;
    return compare != null && compare > priceCents;
  }

  int get discountPercent {
    final compare = compareAtCents;
    if (compare == null || compare <= priceCents) return 0;
    return ((compare - priceCents) * 100 / compare).round();
  }

  static String variantKey(String colorName, String? size) => size == null ? colorName : '$colorName/$size';

  bool isAvailable(String colorName, String? size) => !unavailable.contains(variantKey(colorName, size));

  /// First size that is in stock for [colorName], or null when the product has no sizes
  /// or every size is sold out.
  String? firstAvailableSize(String colorName) {
    for (final s in sizes) {
      if (isAvailable(colorName, s)) return s;
    }
    return null;
  }
}
