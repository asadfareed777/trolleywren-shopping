import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/product.dart';
import '../../core/money.dart';
import '../../state/cart_state.dart';
import '../theme.dart';

/// Product "photo": the product's emoji on a soft studio gradient. Keeps the demo free of
/// third-party imagery; a real store would swap in a cached network image here.
class ProductArt extends StatelessWidget {
  const ProductArt({super.key, required this.product, this.emojiSize = 56, this.radius = 18});

  final Product product;
  final double emojiSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: product.category.tint,
        ),
      ),
      child: Center(child: Text(product.emoji, style: TextStyle(fontSize: emojiSize))),
    );
  }
}

class EmojiTile extends StatelessWidget {
  const EmojiTile({super.key, required this.emoji, required this.colors, this.size = 64});

  final String emoji;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

class HeartButton extends ConsumerWidget {
  const HeartButton({super.key, required this.productId, this.size = 36});

  final String productId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(wishlistProvider.select((ids) => ids.contains(productId)));
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => ref.read(wishlistProvider.notifier).toggle(productId),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: size * 0.52,
            color: saved ? TrolleywrenColors.rose : TrolleywrenColors.ink,
            semanticLabel: saved ? 'Remove from saved' : 'Save',
          ),
        ),
      ),
    );
  }
}

class RatingRow extends StatelessWidget {
  const RatingRow({super.key, required this.rating, required this.count, this.size = 12});

  final double rating;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: size + 4, color: TrolleywrenColors.sun),
        const SizedBox(width: 2),
        Text(rating.toStringAsFixed(1), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700)),
        Flexible(
          child: Text(
            ' (${groupThousands(count)})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: size, color: TrolleywrenColors.muted),
          ),
        ),
      ],
    );
  }
}

String groupThousands(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

class PriceLabel extends StatelessWidget {
  const PriceLabel({super.key, required this.product, this.size = 15});

  final Product product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final compare = product.compareAtCents;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(product.priceCents.money, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800)),
        if (compare != null && product.onSale) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              compare.money,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: size * 0.78,
                color: TrolleywrenColors.muted,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = TrolleywrenColors.brand, this.background, this.fontSize = 11});

  final String text;
  final Color color;
  final Color? background;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    required this.max,
    this.compact = false,
  });

  final int value;
  final int min;
  final int max;
  final bool compact;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final box = compact ? 30.0 : 40.0;
    Widget button(IconData icon, bool enabled, int next, String label) => SizedBox(
          width: box,
          height: box,
          child: IconButton(
            padding: EdgeInsets.zero,
            iconSize: compact ? 16 : 20,
            tooltip: label,
            onPressed: enabled ? () => onChanged(next) : null,
            icon: Icon(icon),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: TrolleywrenColors.line),
        borderRadius: BorderRadius.circular(compact ? 10 : 14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove_rounded, value > min, value - 1, 'Decrease'),
          SizedBox(
            width: compact ? 22 : 32,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: compact ? 14 : 16)),
          ),
          button(Icons.add_rounded, value < max, value + 1, 'Increase'),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class WhiteCard extends StatelessWidget {
  const WhiteCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TrolleywrenColors.line),
      ),
      child: child,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.emoji,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String emoji;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: TrolleywrenColors.soft, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 44)),
            ),
            const SizedBox(height: 20),
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: TrolleywrenColors.muted, height: 1.4)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Label/value row used in order summaries.
class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key, this.valueColor, this.bold = false});

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 17 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? TrolleywrenColors.ink : TrolleywrenColors.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style.copyWith(color: valueColor ?? TrolleywrenColors.ink)),
        ],
      ),
    );
  }
}
