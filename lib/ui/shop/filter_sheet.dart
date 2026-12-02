import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../state/providers.dart';
import '../theme.dart';

Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => const _FilterSheet(),
  );
}

/// Edits a draft of the filters and shows a live result count before applying.
class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  static const _priceSteps = [2500, 5000, 7500, 10000, 15000, 20000, 30000];
  late int _priceIndex; // last index = any price
  late double _minRating;
  late bool _onSaleOnly;

  @override
  void initState() {
    super.initState();
    final q = ref.read(catalogQueryProvider);
    final max = q.maxPriceCents;
    _priceIndex = max == null ? _priceSteps.length - 1 : _priceSteps.indexWhere((s) => s >= max).clamp(0, _priceSteps.length - 1);
    _minRating = q.minRating;
    _onSaleOnly = q.onSaleOnly;
  }

  int? get _maxPrice => _priceIndex == _priceSteps.length - 1 ? null : _priceSteps[_priceIndex];

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(catalogQueryProvider).copyWith(
          maxPriceCents: () => _maxPrice,
          minRating: _minRating,
          onSaleOnly: _onSaleOnly,
        );
    final products = ref.watch(productsProvider).valueOrNull ?? const [];
    final count = draft.apply(products).length;
    final maxPrice = _maxPrice;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Filters', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Text('Max price', style: TextStyle(fontWeight: FontWeight.w700))),
                Text(
                  maxPrice == null ? 'Any price' : 'Up to ${maxPrice.money}',
                  style: const TextStyle(color: TrolleywrenColors.brand, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Slider(
              value: _priceIndex.toDouble(),
              min: 0,
              max: (_priceSteps.length - 1).toDouble(),
              divisions: _priceSteps.length - 1,
              onChanged: (v) => setState(() => _priceIndex = v.round()),
            ),
            const SizedBox(height: 8),
            const Text('Rating', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in const [(0.0, 'Any'), (4.0, '4.0 ★ & up'), (4.5, '4.5 ★ & up')])
                  ChoiceChip(
                    label: Text(label),
                    selected: _minRating == value,
                    onSelected: (_) => setState(() => _minRating = value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('On sale only', style: TextStyle(fontWeight: FontWeight.w700)),
              value: _onSaleOnly,
              onChanged: (v) => setState(() => _onSaleOnly = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _priceIndex = _priceSteps.length - 1;
                    _minRating = 0;
                    _onSaleOnly = false;
                  }),
                  child: const Text('Reset'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      ref.read(catalogQueryProvider.notifier).setFilters(
                            maxPriceCents: maxPrice,
                            minRating: _minRating,
                            onSaleOnly: _onSaleOnly,
                          );
                      Navigator.of(context).pop();
                    },
                    child: Text('Show $count ${count == 1 ? 'result' : 'results'}'),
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
