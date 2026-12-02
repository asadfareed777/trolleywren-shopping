import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'state/cart_state.dart';
import 'state/providers.dart';
import 'ui/bag/bag_page.dart';
import 'ui/checkout/checkout_page.dart';
import 'ui/orders/orders_pages.dart';
import 'ui/product/product_page.dart';
import 'ui/saved/saved_page.dart';
import 'ui/shop/shop_page.dart';
import 'ui/theme.dart';

GoRouter buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeShell(),
        routes: [
          GoRoute(
            path: 'product/:id',
            builder: (context, state) => ProductPage(productId: state.pathParameters['id']!),
          ),
          GoRoute(path: 'checkout', builder: (context, state) => const CheckoutPage()),
          GoRoute(
            path: 'order/:id',
            builder: (context, state) => OrderDetailPage(orderId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'order-success/:id',
            builder: (context, state) => OrderSuccessPage(orderId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
}

class TrolleywrenApp extends StatefulWidget {
  const TrolleywrenApp({super.key});

  @override
  State<TrolleywrenApp> createState() => _TrolleywrenAppState();
}

class _TrolleywrenAppState extends State<TrolleywrenApp> {
  late final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Trolleywren',
      debugShowCheckedModeBanner: false,
      theme: buildTrolleywrenTheme(),
      routerConfig: _router,
    );
  }
}

/// Bottom-navigation shell. Tabs live in an IndexedStack so each keeps its scroll position.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);
    final bagCount = ref.watch(cartProvider.select((c) => c.itemCount));
    final savedCount = ref.watch(wishlistProvider.select((ids) => ids.length));
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [ShopPage(), SavedPage(), BagPage(), OrdersPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: ref.read(tabIndexProvider.notifier).select,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Shop',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: savedCount > 0,
              label: Text('$savedCount'),
              child: const Icon(Icons.favorite_border_rounded),
            ),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: 'Saved',
          ),
          NavigationDestination(
            key: const ValueKey('nav-bag'),
            icon: Badge(
              key: const ValueKey('bag-badge'),
              isLabelVisible: bagCount > 0,
              label: Text('$bagCount'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: bagCount > 0,
              label: Text('$bagCount'),
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: 'Bag',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
