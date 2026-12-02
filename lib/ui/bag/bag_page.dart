import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/cart.dart';
import '../../core/domain/pricing.dart';
import '../../core/money.dart';
import '../../state/cart_state.dart';
import '../../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class BagPage extends ConsumerWidget {
  const BagPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final summary = ref.watch(cartSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(cart.isEmpty ? 'My bag' : 'My bag (${cart.itemCount})'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clear(),
              child: const Text('Clear'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: cart.isEmpty
          ? EmptyState(
              emoji: '🛍️',
              title: 'Your bag is empty',
              message: 'Items you add will appear here. Your bag is saved, even if you close the app.',
              actionLabel: 'Start shopping',
              onAction: () => ref.read(tabIndexProvider.notifier).select(TabIndexNotifier.shop),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                _FreeShippingCard(summary: summary),
                const SizedBox(height: 14),
                for (final line in cart.lines) ...[
                  _BagLineTile(key: ValueKey(line.key), line: line),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                _PromoField(cart: cart, summary: summary),
                const SizedBox(height: 14),
                PriceBreakdown(summary: summary),
              ],
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  key: const ValueKey('checkout'),
                  onPressed: () => context.push('/checkout'),
                  child: Text('Checkout · ${summary.totalCents.money}'),
                ),
              ),
            ),
    );
  }
}

class _FreeShippingCard extends StatelessWidget {
  const _FreeShippingCard({required this.summary});

  final PriceSummary summary;

  @override
  Widget build(BuildContext context) {
    final done = summary.qualifiesForFreeShipping;
    return WhiteCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(done ? Icons.local_shipping_rounded : Icons.local_shipping_outlined,
                  size: 20, color: done ? TrolleywrenColors.mint : TrolleywrenColors.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  done
                      ? 'You’ve unlocked free standard shipping'
                      : 'Add ${summary.amountToFreeShippingCents.money} more for free shipping',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: summary.freeShippingProgress,
              minHeight: 8,
              backgroundColor: TrolleywrenColors.line,
              color: done ? TrolleywrenColors.mint : TrolleywrenColors.brand,
            ),
          ),
        ],
      ),
    );
  }
}

class _BagLineTile extends ConsumerWidget {
  const _BagLineTile({super.key, required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cartProvider.notifier);
    final product = ref.watch(productByIdProvider(line.productId)).valueOrNull;
    return Dismissible(
      key: ValueKey('dismiss-${line.key}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => notifier.remove(line.key),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(color: TrolleywrenColors.rose, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: WhiteCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.push('/product/${line.productId}'),
              child: EmojiTile(
                emoji: line.emoji,
                colors: product?.category.tint ?? const [TrolleywrenColors.soft, TrolleywrenColors.soft],
                size: 76,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Color(line.colorArgb),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(line.variantLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(line.totalCents.money,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                      QuantityStepper(
                        compact: true,
                        value: line.quantity,
                        min: 0,
                        max: line.maxQuantity,
                        onChanged: (q) => notifier.setQuantity(line.key, q),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoField extends ConsumerStatefulWidget {
  const _PromoField({required this.cart, required this.summary});

  final Cart cart;
  final PriceSummary summary;

  @override
  ConsumerState<_PromoField> createState() => _PromoFieldState();
}

class _PromoFieldState extends ConsumerState<_PromoField> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final check = ref.read(cartProvider.notifier).applyPromo(_controller.text);
    setState(() => _error = check.error);
    if (check.isValid) {
      _controller.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.cart.promoCode;
    final promo = widget.summary.promo;
    if (code != null) {
      final valid = promo != null;
      return WhiteCard(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            Icon(Icons.local_offer_rounded, color: valid ? TrolleywrenColors.mint : TrolleywrenColors.sun, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(code, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                  Text(
                    promo != null ? promo.description : (widget.summary.promoError ?? ''),
                    style: TextStyle(fontSize: 12.5, color: valid ? TrolleywrenColors.mint : TrolleywrenColors.rose),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove code',
              onPressed: () => ref.read(cartProvider.notifier).removePromo(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('promo-field'),
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _apply(),
            decoration: InputDecoration(
              hintText: 'Promo code',
              prefixIcon: const Icon(Icons.local_offer_outlined),
              errorText: _error,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: TrolleywrenColors.ink, minimumSize: const Size(80, 52)),
            onPressed: _apply,
            child: const Text('Apply'),
          ),
        ),
      ],
    );
  }
}

/// Subtotal → total breakdown, shared by the bag, checkout and order details.
class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({super.key, required this.summary});

  final PriceSummary summary;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        children: [
          SummaryRow('Subtotal (${summary.itemCount} items)', summary.subtotalCents.money),
          if (summary.discountCents > 0)
            SummaryRow('Discount', '-${summary.discountCents.money}', valueColor: TrolleywrenColors.mint),
          SummaryRow(
            '${summary.delivery.label} shipping',
            summary.shippingCents == 0 ? 'Free' : summary.shippingCents.money,
            valueColor: summary.shippingCents == 0 ? TrolleywrenColors.mint : null,
          ),
          SummaryRow('Estimated tax', summary.taxCents.money),
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
          SummaryRow('Total', summary.totalCents.money, bold: true),
        ],
      ),
    );
  }
}
