import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/cart_state.dart';
import '../../state/providers.dart';
import '../widgets/common.dart';
import '../widgets/product_tile.dart';

class SavedPage extends ConsumerWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(wishlistProvider);
    final products = (ref.watch(productsProvider).valueOrNull ?? const []).where((p) => ids.contains(p.id)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(products.isEmpty ? 'Saved' : 'Saved (${products.length})')),
      body: products.isEmpty
          ? EmptyState(
              emoji: '💜',
              title: 'Nothing saved yet',
              message: 'Tap the heart on any product to keep it here for later.',
              actionLabel: 'Browse products',
              onAction: () => ref.read(tabIndexProvider.notifier).select(TabIndexNotifier.shop),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.64,
              ),
              itemCount: products.length,
              itemBuilder: (context, i) => ProductTile(product: products[i]),
            ),
    );
  }
}
