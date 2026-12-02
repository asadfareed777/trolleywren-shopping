import '../core/domain/product.dart';
import 'catalog_data.dart';

abstract interface class CatalogRepository {
  Future<List<Product>> fetchProducts();
}

/// Serves the bundled demo catalogue with a short delay, like a real network call.
/// Swap in an HTTP implementation without touching the UI or state layers.
class FakeCatalogRepository implements CatalogRepository {
  const FakeCatalogRepository({this.latency = const Duration(milliseconds: 600)});

  final Duration latency;

  @override
  Future<List<Product>> fetchProducts() async {
    await Future<void>.delayed(latency);
    return kCatalog;
  }
}
