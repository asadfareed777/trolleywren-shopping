import 'product.dart';

enum SortOption {
  featured('Featured'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  rating('Top rated'),
  newest('Newest');

  const SortOption(this.label);
  final String label;
}

/// Search text, category, filters and sort order for the catalogue. [apply] is a pure
/// function so the whole search experience is unit-tested without Flutter.
class CatalogQuery {
  const CatalogQuery({
    this.text = '',
    this.category,
    this.maxPriceCents,
    this.minRating = 0,
    this.onSaleOnly = false,
    this.sort = SortOption.featured,
  });

  final String text;
  final ProductCategory? category;
  final int? maxPriceCents;
  final double minRating;
  final bool onSaleOnly;
  final SortOption sort;

  /// Number of filters set in the filter sheet (search text and category excluded).
  int get activeFilterCount => (maxPriceCents != null ? 1 : 0) + (minRating > 0 ? 1 : 0) + (onSaleOnly ? 1 : 0);

  /// True when the shopper is searching or filtering, so the home extras are hidden.
  bool get isNarrowed => text.trim().isNotEmpty || activeFilterCount > 0;

  CatalogQuery copyWith({
    String? text,
    ProductCategory? Function()? category,
    int? Function()? maxPriceCents,
    double? minRating,
    bool? onSaleOnly,
    SortOption? sort,
  }) {
    return CatalogQuery(
      text: text ?? this.text,
      category: category != null ? category() : this.category,
      maxPriceCents: maxPriceCents != null ? maxPriceCents() : this.maxPriceCents,
      minRating: minRating ?? this.minRating,
      onSaleOnly: onSaleOnly ?? this.onSaleOnly,
      sort: sort ?? this.sort,
    );
  }

  List<Product> apply(List<Product> products) {
    final tokens = text.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final maxPrice = maxPriceCents;
    final wantedCategory = category;

    final result = products.where((p) {
      if (wantedCategory != null && p.category != wantedCategory) return false;
      if (maxPrice != null && p.priceCents > maxPrice) return false;
      if (p.rating < minRating) return false;
      if (onSaleOnly && !p.onSale) return false;
      if (tokens.isEmpty) return true;
      final haystack = '${p.name} ${p.brand} ${p.category.label}'.toLowerCase();
      return tokens.every(haystack.contains);
    }).toList();

    // List.sort is not stable, so ties fall back to catalogue order.
    final position = <String, int>{for (var i = 0; i < products.length; i++) products[i].id: i};
    int tieBreak(Product a, Product b) => position[a.id]!.compareTo(position[b.id]!);
    int Function(Product, Product)? compare;
    switch (sort) {
      case SortOption.featured:
        compare = null;
      case SortOption.priceLow:
        compare = (a, b) => a.priceCents.compareTo(b.priceCents);
      case SortOption.priceHigh:
        compare = (a, b) => b.priceCents.compareTo(a.priceCents);
      case SortOption.rating:
        compare = (a, b) {
          final byRating = b.rating.compareTo(a.rating);
          return byRating != 0 ? byRating : b.reviewCount.compareTo(a.reviewCount);
        };
      case SortOption.newest:
        compare = (a, b) => b.newness.compareTo(a.newness);
    }
    final primary = compare;
    if (primary != null) {
      result.sort((a, b) {
        final c = primary(a, b);
        return c != 0 ? c : tieBreak(a, b);
      });
    }
    return result;
  }
}
