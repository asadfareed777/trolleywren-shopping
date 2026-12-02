import 'package:trolleywren/core/domain/cart.dart';
import 'package:trolleywren/core/domain/product.dart';
import 'package:trolleywren/data/catalog_data.dart';
import 'package:trolleywren/data/catalog_repository.dart';
import 'package:trolleywren/data/local_store.dart';
import 'package:trolleywren/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tuesday 1 December 2026, 10:00.
final fixedNow = DateTime(2026, 12, 1, 10);

Product product(String id) => kCatalog.firstWhere((p) => p.id == id);

CartLine line(String id, {int color = 0, String? size, int quantity = 1}) {
  final p = product(id);
  return CartLine.fromProduct(p, color: p.colors[color], size: size, quantity: quantity);
}

/// Overrides shared by unit and widget tests: instant catalogue, fixed clock,
/// no payment delay and an in-memory store.
List<Override> testOverrides({LocalStore? store}) => [
      localStoreProvider.overrideWithValue(store ?? InMemoryStore()),
      catalogRepositoryProvider.overrideWithValue(const FakeCatalogRepository(latency: Duration.zero)),
      clockProvider.overrideWithValue(() => fixedNow),
      paymentDelayProvider.overrideWithValue(Duration.zero),
    ];

ProviderContainer makeContainer({LocalStore? store}) {
  final container = ProviderContainer(overrides: testOverrides(store: store));
  addTearDown(container.dispose);
  return container;
}
