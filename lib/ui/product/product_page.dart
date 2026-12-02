import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/product.dart';
import '../../core/money.dart';
import '../../state/cart_state.dart';
import '../../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ProductPage extends ConsumerWidget {
  const ProductPage({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(productByIdProvider(productId)).when(
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, __) => Scaffold(
            appBar: AppBar(),
            body: const EmptyState(emoji: '📡', title: 'Couldn’t load product', message: 'Please try again.'),
          ),
          data: (product) => product == null
              ? Scaffold(
                  appBar: AppBar(),
                  body: const EmptyState(emoji: '🤔', title: 'Product not found', message: 'It may have sold out.'),
                )
              : _ProductView(product: product),
        );
  }
}

class _ProductView extends ConsumerStatefulWidget {
  const _ProductView({required this.product});

  final Product product;

  @override
  ConsumerState<_ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends ConsumerState<_ProductView> {
  late ProductColor _color = widget.product.colors.first;
  late String? _size = widget.product.firstAvailableSize(_color.name);
  int _quantity = 1;
  bool _added = false;
  bool _capped = false;

  Product get _p => widget.product;
  bool get _available => _p.sizes.isEmpty ? _p.isAvailable(_color.name, null) : _size != null;

  void _selectColor(ProductColor color) {
    setState(() {
      _color = color;
      final size = _size;
      if (size == null || !_p.isAvailable(color.name, size)) _size = _p.firstAvailableSize(color.name);
      _added = false;
    });
  }

  void _add() {
    final result = ref.read(cartProvider.notifier).add(_p, color: _color, size: _size, quantity: _quantity);
    setState(() {
      _added = true;
      _capped = result.capped;
    });
  }

  void _openBag() {
    ref.read(tabIndexProvider.notifier).select(TabIndexNotifier.bag);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                SizedBox(
                  height: 340 + top,
                  width: double.infinity,
                  child: ProductArt(product: p, emojiSize: 150, radius: 0),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: top + 8,
                  child: Row(
                    children: [
                      _RoundButton(
                        key: const ValueKey('back'),
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () => context.canPop() ? context.pop() : context.go('/'),
                      ),
                      const Spacer(),
                      HeartButton(productId: p.id, size: 44),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.brand.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: TrolleywrenColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(p.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      RatingRow(rating: p.rating, count: p.reviewCount, size: 13),
                      const Spacer(),
                      if (p.onSale) Pill('Save ${p.discountPercent}%', color: TrolleywrenColors.rose, fontSize: 12),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PriceLabel(product: p, size: 24),
                  const SizedBox(height: 24),
                  _OptionLabel('Colour', _color.name),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final c in p.colors)
                        _Swatch(color: c, selected: c.name == _color.name, onTap: () => _selectColor(c)),
                    ],
                  ),
                  if (p.sizes.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    _OptionLabel('Size', _size ?? 'Sold out'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in p.sizes)
                          _SizeChip(
                            label: s,
                            selected: s == _size,
                            enabled: p.isAvailable(_color.name, s),
                            onTap: () => setState(() {
                              _size = s;
                              _added = false;
                            }),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(child: Text('Quantity', style: TextStyle(fontWeight: FontWeight.w700))),
                      QuantityStepper(
                        value: _quantity,
                        max: p.maxPerOrder,
                        onChanged: (v) => setState(() {
                          _quantity = v;
                          _added = false;
                        }),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Limit ${p.maxPerOrder} per order',
                      style: const TextStyle(fontSize: 12, color: TrolleywrenColors.muted),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text('About', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(p.description, style: const TextStyle(color: TrolleywrenColors.muted, height: 1.5)),
                  const SizedBox(height: 12),
                  for (final h in p.highlights)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 18, color: TrolleywrenColors.mint),
                          const SizedBox(width: 10),
                          Expanded(child: Text(h, style: const TextStyle(fontWeight: FontWeight.w500))),
                        ],
                      ),
                    ),
                  const SizedBox(height: 26),
                  _ReviewSummary(product: p),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: TrolleywrenColors.line)),
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _capped ? 'Limit reached' : 'Total',
                    style: TextStyle(fontSize: 12, color: _capped ? TrolleywrenColors.rose : TrolleywrenColors.muted),
                  ),
                  Text(
                    (p.priceCents * _quantity).money,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('add-to-bag'),
                  style: _added ? FilledButton.styleFrom(backgroundColor: TrolleywrenColors.mint) : null,
                  onPressed: !_available ? null : (_added ? _openBag : _add),
                  icon: Icon(_added ? Icons.check_rounded : Icons.shopping_bag_outlined),
                  label: Text(!_available ? 'Sold out' : (_added ? 'Added · View bag' : 'Add to bag')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: Colors.black26,
      child: IconButton(tooltip: tooltip, onPressed: onTap, icon: Icon(icon)),
    );
  }
}

class _OptionLabel extends StatelessWidget {
  const _OptionLabel(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: value, style: const TextStyle(color: TrolleywrenColors.muted)),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final ProductColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: color.name,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? TrolleywrenColors.ink : Colors.transparent, width: 2),
          ),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Color(color.argb),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black12),
            ),
          ),
        ),
      ),
    );
  }
}

class _SizeChip extends StatelessWidget {
  const _SizeChip({required this.label, required this.selected, required this.enabled, required this.onTap});

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : (enabled ? TrolleywrenColors.ink : TrolleywrenColors.muted.withValues(alpha: 0.5));
    return Material(
      color: selected ? TrolleywrenColors.ink : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minWidth: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? TrolleywrenColors.ink : TrolleywrenColors.line),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: fg,
              decoration: enabled ? null : TextDecoration.lineThrough,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final total = product.reviewCount == 0 ? 1 : product.reviewCount;
    return WhiteCard(
      child: Row(
        children: [
          Column(
            children: [
              Text(product.rating.toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= product.rating.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 16,
                      color: TrolleywrenColors.sun,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text('${groupThousands(product.reviewCount)} reviews',
                  style: const TextStyle(fontSize: 12, color: TrolleywrenColors.muted)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < 5; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(width: 14, child: Text('${5 - i}', style: const TextStyle(fontSize: 12))),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: product.ratingHistogram[i] / total,
                              minHeight: 7,
                              backgroundColor: TrolleywrenColors.line,
                              color: TrolleywrenColors.sun,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
