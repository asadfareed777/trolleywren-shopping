import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/domain/checkout.dart';
import '../../core/domain/pricing.dart';
import '../../core/money.dart';
import '../../state/cart_state.dart';
import '../../state/checkout_state.dart';
import '../../state/providers.dart';
import '../bag/bag_page.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'card_formatters.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  late final Map<String, TextEditingController> _address;
  late final Map<String, TextEditingController> _card;

  @override
  void initState() {
    super.initState();
    final s = ref.read(checkoutProvider);
    _address = {
      'fullName': TextEditingController(text: s.address.fullName),
      'line1': TextEditingController(text: s.address.line1),
      'line2': TextEditingController(text: s.address.line2),
      'city': TextEditingController(text: s.address.city),
      'postalCode': TextEditingController(text: s.address.postalCode),
      'phone': TextEditingController(text: s.address.phone),
    };
    _card = {
      'number': TextEditingController(text: s.card.number),
      'expiry': TextEditingController(text: s.card.expiry),
      'cvc': TextEditingController(text: s.card.cvc),
      'holder': TextEditingController(text: s.card.holder),
    };
  }

  @override
  void dispose() {
    for (final c in [..._address.values, ..._card.values]) {
      c.dispose();
    }
    super.dispose();
  }

  CheckoutNotifier get _notifier => ref.read(checkoutProvider.notifier);

  void _syncAddress() => _notifier.updateAddress(Address(
        fullName: _address['fullName']!.text,
        line1: _address['line1']!.text,
        line2: _address['line2']!.text,
        city: _address['city']!.text,
        postalCode: _address['postalCode']!.text,
        phone: _address['phone']!.text,
      ));

  void _syncCard() => _notifier.updateCard(CardForm(
        number: _card['number']!.text,
        expiry: _card['expiry']!.text,
        cvc: _card['cvc']!.text,
        holder: _card['holder']!.text,
      ));

  void _useTestCard() {
    _card['number']!.text = '4242 4242 4242 4242';
    _card['expiry']!.text = '12/29';
    _card['cvc']!.text = '123';
    _card['holder']!.text = ref.read(checkoutProvider).address.fullName;
    _syncCard();
  }

  Future<void> _primaryAction(CheckoutState s) async {
    FocusScope.of(context).unfocus();
    switch (s.step) {
      case CheckoutStep.address:
        _syncAddress();
        _notifier.submitAddress();
      case CheckoutStep.delivery:
        _notifier.submitDelivery();
      case CheckoutStep.payment:
        _syncCard();
        final order = await _notifier.placeOrder();
        if (!mounted || order == null) return;
        context.go('/order-success/${order.id}');
    }
  }

  void _back() {
    if (!_notifier.back()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(checkoutProvider);
    final summary = ref.watch(cartSummaryProvider);
    final label = switch (s.step) {
      CheckoutStep.address => 'Continue to delivery',
      CheckoutStep.delivery => 'Continue to payment',
      CheckoutStep.payment => 'Pay ${summary.totalCents.money}',
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Back', onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
        title: const Text('Checkout'),
      ),
      body: Column(
        children: [
          _StepHeader(current: s.step),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: switch (s.step) {
                  CheckoutStep.address => _AddressStep(
                      key: const ValueKey('address'),
                      controllers: _address,
                      errors: s.addressErrors,
                    ),
                  CheckoutStep.delivery => _DeliveryStep(key: const ValueKey('delivery'), address: s.address),
                  CheckoutStep.payment => _PaymentStep(
                      key: const ValueKey('payment'),
                      controllers: _card,
                      errors: s.cardErrors,
                      card: s.card,
                      onChanged: _syncCard,
                      onUseTestCard: _useTestCard,
                      summary: summary,
                    ),
                },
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text('${summary.itemCount} items · ${summary.delivery.label} shipping',
                      style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 13)),
                  const Spacer(),
                  Text(summary.totalCents.money, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('checkout-primary'),
                  onPressed: s.placing ? null : () => _primaryAction(s),
                  child: s.placing
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            ),
                            SizedBox(width: 12),
                            Text('Processing payment…'),
                          ],
                        )
                      : Text(label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.current});

  final CheckoutStep current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Row(
        children: [
          for (final step in CheckoutStep.values) ...[
            if (step.index > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: step.index <= current.index ? TrolleywrenColors.brand : TrolleywrenColors.line,
                ),
              ),
            _StepDot(step: step, current: current),
          ],
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.step, required this.current});

  final CheckoutStep step;
  final CheckoutStep current;

  @override
  Widget build(BuildContext context) {
    final done = step.index < current.index;
    final active = step == current;
    final filled = done || active;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: filled ? TrolleywrenColors.brand : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: filled ? TrolleywrenColors.brand : TrolleywrenColors.line, width: 1.5),
          ),
          alignment: Alignment.center,
          child: done
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text(
                  '${step.index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : TrolleywrenColors.muted,
                  ),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          step.label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: filled ? TrolleywrenColors.ink : TrolleywrenColors.muted,
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.error,
    this.keyboardType,
    this.formatters,
    this.onChanged,
    this.icon,
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final String? error;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged;
  final IconData? icon;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: formatters,
        onChanged: onChanged,
        textCapitalization: capitalization,
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          prefixIcon: icon == null ? null : Icon(icon),
        ),
      ),
    );
  }
}

class _AddressStep extends StatelessWidget {
  const _AddressStep({super.key, required this.controllers, required this.errors});

  final Map<String, TextEditingController> controllers;
  final Map<String, String> errors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Where should we send it?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        _Field(
          controller: controllers['fullName']!,
          label: 'Full name',
          error: errors['fullName'],
          icon: Icons.person_outline_rounded,
          capitalization: TextCapitalization.words,
        ),
        _Field(
          controller: controllers['line1']!,
          label: 'Street address',
          error: errors['line1'],
          icon: Icons.home_outlined,
        ),
        _Field(controller: controllers['line2']!, label: 'Apartment, suite (optional)'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: _Field(controller: controllers['city']!, label: 'City', error: errors['city']),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _Field(
                controller: controllers['postalCode']!,
                label: 'Postal code',
                error: errors['postalCode'],
              ),
            ),
          ],
        ),
        _Field(
          controller: controllers['phone']!,
          label: 'Phone',
          error: errors['phone'],
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }
}

class _DeliveryStep extends ConsumerWidget {
  const _DeliveryStep({super.key, required this.address});

  final Address address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(deliveryProvider);
    final summary = ref.watch(cartSummaryProvider);
    final policy = ref.watch(pricingPolicyProvider);
    final now = ref.watch(clockProvider)();
    final cart = ref.watch(cartProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('How fast do you need it?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        for (final option in DeliveryOption.values) ...[
          _DeliveryCard(
            option: option,
            selected: option == selected,
            feeCents: policy.shippingCents(option, cart.subtotalCents, summary.promo),
            window: option.window(now),
            onTap: () => ref.read(deliveryProvider.notifier).select(option),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
        const Text('Delivering to', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        WhiteCard(
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: TrolleywrenColors.brand),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(address.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(address.oneLine, style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    required this.option,
    required this.selected,
    required this.feeCents,
    required this.window,
    required this.onTap,
  });

  final DeliveryOption option;
  final bool selected;
  final int feeCents;
  final String window;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? TrolleywrenColors.soft : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? TrolleywrenColors.brand : TrolleywrenColors.line, width: selected ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? TrolleywrenColors.brand : TrolleywrenColors.muted,
              ),
              const SizedBox(width: 12),
              Text(option == DeliveryOption.express ? '⚡' : '📦', style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${option.label} · ${option.eta}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('Arrives $window', style: const TextStyle(color: TrolleywrenColors.muted, fontSize: 12.5)),
                  ],
                ),
              ),
              Text(
                feeCents == 0 ? 'Free' : feeCents.money,
                style: TextStyle(fontWeight: FontWeight.w800, color: feeCents == 0 ? TrolleywrenColors.mint : TrolleywrenColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentStep extends StatelessWidget {
  const _PaymentStep({
    super.key,
    required this.controllers,
    required this.errors,
    required this.card,
    required this.onChanged,
    required this.onUseTestCard,
    required this.summary,
  });

  final Map<String, TextEditingController> controllers;
  final Map<String, String> errors;
  final CardForm card;
  final VoidCallback onChanged;
  final VoidCallback onUseTestCard;
  final PriceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CardPreview(card: card),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onUseTestCard,
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: const Text('Use test card'),
          ),
        ),
        _Field(
          controller: controllers['number']!,
          label: 'Card number',
          error: errors['number'],
          icon: Icons.credit_card_rounded,
          keyboardType: TextInputType.number,
          formatters: const [CardNumberFormatter()],
          onChanged: (_) => onChanged(),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Field(
                controller: controllers['expiry']!,
                label: 'Expiry (MM/YY)',
                error: errors['expiry'],
                keyboardType: TextInputType.number,
                formatters: const [ExpiryFormatter()],
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Field(
                controller: controllers['cvc']!,
                label: 'CVC',
                error: errors['cvc'],
                keyboardType: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                onChanged: (_) => onChanged(),
              ),
            ),
          ],
        ),
        _Field(
          controller: controllers['holder']!,
          label: 'Name on card',
          error: errors['holder'],
          capitalization: TextCapitalization.words,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 6),
        PriceBreakdown(summary: summary),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: TrolleywrenColors.muted),
            SizedBox(width: 6),
            Text('Demo checkout: no real payment is taken',
                style: TextStyle(fontSize: 12, color: TrolleywrenColors.muted)),
          ],
        ),
      ],
    );
  }
}

class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.card});

  final CardForm card;

  @override
  Widget build(BuildContext context) {
    final digits = PaymentValidator.digitsOf(card.number);
    final masked = StringBuffer();
    for (var i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) masked.write(' ');
      masked.write(i < digits.length ? digits[i] : '•');
    }
    final holder = card.holder.trim().isEmpty ? 'YOUR NAME' : card.holder.trim().toUpperCase();
    final expiry = card.expiry.isEmpty ? 'MM/YY' : card.expiry;
    return AspectRatio(
      aspectRatio: 1.62,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A1E5C), TrolleywrenColors.brand, Color(0xFFB794FF)],
          ),
          boxShadow: [
            BoxShadow(color: TrolleywrenColors.brand.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD166),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const Spacer(),
                Text(
                  card.brand.label.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1.5),
                ),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                masked.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    holder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, letterSpacing: 1),
                  ),
                ),
                Text(expiry, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
