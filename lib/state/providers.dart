import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/catalog_query.dart';
import '../core/domain/pricing.dart';
import '../core/domain/product.dart';
import '../data/catalog_repository.dart';
import '../data/local_store.dart';

// ── Infrastructure (overridden in main() and in tests) ─────────────────────────

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final localStoreProvider = Provider<LocalStore>((ref) => InMemoryStore());

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) => const FakeCatalogRepository());

final pricingPolicyProvider = Provider<PricingPolicy>((ref) => const PricingPolicy());

/// Simulated payment processing time.
final paymentDelayProvider = Provider<Duration>((ref) => const Duration(milliseconds: 1400));

// ── Navigation ────────────────────────────────────────────────────────────────

class TabIndexNotifier extends Notifier<int> {
  static const shop = 0, saved = 1, bag = 2, orders = 3;

  @override
  int build() => shop;

  void select(int index) => state = index;
}

final tabIndexProvider = NotifierProvider<TabIndexNotifier, int>(TabIndexNotifier.new);

// ── Catalogue ─────────────────────────────────────────────────────────────────

final productsProvider = FutureProvider<List<Product>>((ref) {
  return ref.watch(catalogRepositoryProvider).fetchProducts();
});

final productByIdProvider = Provider.family<AsyncValue<Product?>, String>((ref, id) {
  return ref.watch(productsProvider).whenData((products) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  });
});

class CatalogQueryNotifier extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  void setText(String text) => state = state.copyWith(text: text);

  void setCategory(ProductCategory? category) => state = state.copyWith(category: () => category);

  void setSort(SortOption sort) => state = state.copyWith(sort: sort);

  void setFilters({int? maxPriceCents, double minRating = 0, bool onSaleOnly = false}) {
    state = state.copyWith(
      maxPriceCents: () => maxPriceCents,
      minRating: minRating,
      onSaleOnly: onSaleOnly,
    );
  }

  void clearFilters() => setFilters();
}

final catalogQueryProvider = NotifierProvider<CatalogQueryNotifier, CatalogQuery>(CatalogQueryNotifier.new);

/// Products matching the current search, filters and sort.
final visibleProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final query = ref.watch(catalogQueryProvider);
  return ref.watch(productsProvider).whenData(query.apply);
});

/// Most-reviewed products for the "Trending" row.
final trendingProvider = Provider<List<Product>>((ref) {
  final products = ref.watch(productsProvider).valueOrNull ?? const <Product>[];
  final sorted = [...products]..sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
  return sorted.take(5).toList();
});
