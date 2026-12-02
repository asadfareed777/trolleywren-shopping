import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/catalog_query.dart';
import '../../core/domain/product.dart';
import '../../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_tile.dart';
import 'filter_sheet.dart';

class ShopPage extends ConsumerStatefulWidget {
  const ShopPage({super.key});

  @override
  ConsumerState<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends ConsumerState<ShopPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(catalogQueryProvider);
    final visible = ref.watch(visibleProductsProvider);
    final notifier = ref.read(catalogQueryProvider.notifier);
    final showExtras = !query.isNarrowed && query.category == null;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(productsProvider.future),
        child: CustomScrollView(
          key: const ValueKey('shop-scroll'),
          slivers: [
            const SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: notifier.setText,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search products, brands…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: query.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _search.clear();
                                    notifier.setText('');
                                  },
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FilterButton(count: query.activeFilterCount),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _CategoryStrip(selected: query.category, onSelected: notifier.setCategory)),
            if (showExtras) ...[
              const SliverToBoxAdapter(child: _PromoBanner()),
              const SliverToBoxAdapter(child: _TrendingRow()),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
                child: SectionHeader(
                  showExtras ? 'All products' : '${visible.valueOrNull?.length ?? 0} results',
                  trailing: _SortMenu(selected: query.sort, onSelected: notifier.setSort),
                ),
              ),
            ),
            ...visible.when<List<Widget>>(
              loading: () => [
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              ],
              error: (error, _) => [
                SliverToBoxAdapter(
                  child: EmptyState(
                    emoji: '📡',
                    title: 'Couldn’t load products',
                    message: 'Check your connection and try again.',
                    actionLabel: 'Retry',
                    onAction: () => ref.invalidate(productsProvider),
                  ),
                ),
              ],
              data: (products) => [
                if (products.isEmpty)
                  SliverToBoxAdapter(
                    child: EmptyState(
                      emoji: '🔍',
                      title: 'No matches',
                      message: 'Try a different search or clear your filters.',
                      actionLabel: 'Clear filters',
                      onAction: () {
                        _search.clear();
                        notifier.setText('');
                        notifier.setCategory(null);
                        notifier.clearFilters();
                      },
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.64,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => ProductTile(key: ValueKey('tile-${products[i].id}'), product: products[i]),
                        childCount: products.length,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Good to see you 👋', style: TextStyle(color: TrolleywrenColors.muted, fontSize: 14)),
                SizedBox(height: 2),
                Text('Find your next favourite', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [TrolleywrenColors.brand, TrolleywrenColors.brandDark]),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.shopping_bag_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: TrolleywrenColors.rose,
      child: Material(
        color: TrolleywrenColors.ink,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showFilterSheet(context),
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.tune_rounded, color: Colors.white, semanticLabel: 'Filters'),
          ),
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.selected, required this.onSelected});

  final ProductCategory? selected;
  final ValueChanged<ProductCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <(ProductCategory?, String, String)>[
      (null, 'All', '✨'),
      for (final c in ProductCategory.values) (c, c.label, c.emoji),
    ];
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (category, label, emoji) = items[i];
          final active = category == selected;
          return Material(
            color: active ? TrolleywrenColors.ink : Colors.white,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onSelected(category),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: active ? TrolleywrenColors.ink : TrolleywrenColors.line),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$emoji  $label',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : TrolleywrenColors.ink,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [TrolleywrenColors.brand, TrolleywrenColors.brandDark],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'WELCOME OFFER',
                    style: TextStyle(color: Color(0xFFFFD166), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '10% off your first order',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Use code WELCOME10 · free shipping over \$75',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const Text('🛍️', style: TextStyle(fontSize: 58)),
          ],
        ),
      ),
    );
  }
}

class _TrendingRow extends ConsumerWidget {
  const _TrendingRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trending = ref.watch(trendingProvider);
    if (trending.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
          child: SectionHeader('Trending now'),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: trending.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => TrendingCard(
              key: ValueKey('trend-${trending[i].id}'),
              product: trending[i],
              rank: i + 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.selected, required this.onSelected});

  final SortOption selected;
  final ValueChanged<SortOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortOption>(
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final o in SortOption.values) PopupMenuItem(value: o, child: Text(o.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.swap_vert_rounded, size: 18, color: TrolleywrenColors.brand),
            const SizedBox(width: 4),
            Text(
              selected.label,
              style: const TextStyle(color: TrolleywrenColors.brand, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
