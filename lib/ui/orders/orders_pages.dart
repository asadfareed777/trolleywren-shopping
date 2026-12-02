import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/order.dart';
import '../../core/money.dart';
import '../../state/checkout_state.dart';
import '../../state/providers.dart';
import '../bag/bag_page.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: orders.isEmpty
          ? const EmptyState(emoji: '📦', title: 'No orders yet', message: 'Your orders will show up here.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _OrderCard(order: orders[i]),
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final delivered = order.status == OrderStatus.delivered;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/order/${order.id}'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TrolleywrenColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.id, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 2),
                        Text('Placed ${shortDate(order.placedAt)}',
                            style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Pill(order.status.label, color: delivered ? TrolleywrenColors.mint : TrolleywrenColors.brand, fontSize: 12),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final line in order.lines.take(4))
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: EmojiTile(
                        emoji: line.emoji,
                        colors: const [TrolleywrenColors.soft, Color(0xFFE2DAFF)],
                        size: 46,
                      ),
                    ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(order.summary.totalCents.money,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'}',
                          style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: order.progress == 0 ? 0.04 : order.progress,
                  minHeight: 6,
                  backgroundColor: TrolleywrenColors.line,
                  color: delivered ? TrolleywrenColors.mint : TrolleywrenColors.brand,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                delivered ? 'Delivered' : 'Arrives ${order.deliveryWindow}',
                style: const TextStyle(fontSize: 12.5, color: TrolleywrenColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ordersProvider);
    final order = ref.read(ordersProvider.notifier).byId(orderId);
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(emoji: '🤔', title: 'Order not found', message: 'It may belong to another account.'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Order ${order.id}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          WhiteCard(child: _Timeline(order: order)),
          const SizedBox(height: 14),
          WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Items', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 10),
                for (final line in order.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        EmojiTile(emoji: line.emoji, colors: const [TrolleywrenColors.soft, Color(0xFFE2DAFF)], size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(line.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${line.variantLabel} · Qty ${line.quantity}',
                                  style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
                            ],
                          ),
                        ),
                        Text(line.totalCents.money, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WhiteCard(
            child: Column(
              children: [
                _InfoRow(icon: Icons.location_on_outlined, title: order.address.fullName, subtitle: order.address.oneLine),
                const Divider(height: 24),
                _InfoRow(
                  icon: Icons.local_shipping_outlined,
                  title: '${order.delivery.label} delivery',
                  subtitle: order.delivery.eta,
                ),
                const Divider(height: 24),
                _InfoRow(icon: Icons.credit_card_rounded, title: 'Payment', subtitle: order.paymentLabel),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PriceBreakdown(summary: order.summary),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: TrolleywrenColors.brand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(subtitle, style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final steps = OrderStatus.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          order.status == OrderStatus.delivered ? 'Delivered' : 'Arriving ${order.deliveryWindow}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i <= order.status.index ? TrolleywrenColors.brand : Colors.white,
                          border: Border.all(
                            color: i <= order.status.index ? TrolleywrenColors.brand : TrolleywrenColors.line,
                            width: 2,
                          ),
                        ),
                        child: i <= order.status.index
                            ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
                            : null,
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: i < order.status.index ? TrolleywrenColors.brand : TrolleywrenColors.line,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: i <= order.status.index ? TrolleywrenColors.ink : TrolleywrenColors.muted,
                          ),
                        ),
                        Text(steps[i].detail, style: const TextStyle(fontSize: 12.5, color: TrolleywrenColors.muted)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Confirmation shown after a successful payment.
class OrderSuccessPage extends ConsumerWidget {
  const OrderSuccessPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ordersProvider);
    final order = ref.read(ordersProvider.notifier).byId(orderId);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Color(0xFF22C55E), TrolleywrenColors.mint]),
                  ),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 64),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Order placed!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                order == null
                    ? 'Thanks for shopping with Trolleywren.'
                    : 'Order ${order.id} arrives ${order.deliveryWindow}.\nWe’ll keep you posted.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: TrolleywrenColors.muted, height: 1.5),
              ),
              if (order != null) ...[
                const SizedBox(height: 24),
                WhiteCard(
                  child: Column(
                    children: [
                      SummaryRow('Items', '${order.itemCount}'),
                      SummaryRow('Paid with', order.paymentLabel),
                      SummaryRow('Total paid', order.summary.totalCents.money, bold: true),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.go('/order/$orderId'),
                  child: const Text('Track order'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  ref.read(tabIndexProvider.notifier).select(TabIndexNotifier.shop);
                  context.go('/');
                },
                child: const Text('Continue shopping'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
