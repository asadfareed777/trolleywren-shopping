import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/product.dart';
import '../../core/money.dart';
import '../theme.dart';
import 'common.dart';

/// Grid card: art with badge and save button, brand, name, rating and price.
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final tag = product.tag;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => context.push('/product/${product.id}'),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: ProductArt(product: product, emojiSize: 58)),
                    if (product.onSale)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Pill('-${product.discountPercent}%', color: Colors.white, background: TrolleywrenColors.rose),
                      )
                    else if (tag != null)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Pill(tag, color: TrolleywrenColors.ink, background: Colors.white),
                      ),
                    Positioned(right: 6, top: 6, child: HeartButton(productId: product.id, size: 32)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.brand.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                        color: TrolleywrenColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    RatingRow(rating: product.rating, count: product.reviewCount, size: 11.5),
                    const SizedBox(height: 6),
                    PriceLabel(product: product),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal card for the "Trending" row.
class TrendingCard extends StatelessWidget {
  const TrendingCard({super.key, required this.product, required this.rank});

  final Product product;
  final int rank;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 148,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/product/${product.id}'),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: ProductArt(product: product, emojiSize: 46, radius: 14)),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Pill('#$rank', color: Colors.white, background: TrolleywrenColors.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(product.priceCents.money, style: const TextStyle(fontSize: 13, color: TrolleywrenColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
