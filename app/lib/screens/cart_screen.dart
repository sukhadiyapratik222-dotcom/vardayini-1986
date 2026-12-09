import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProv = context.watch<CartProvider>();

    if (cartProv.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.canvas,
        appBar: AppBar(title: const Text('Your Sweet Cart')),
        body: const EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          message: 'Explore our authentic Gujarati mithai & farsan and add your favorites!',
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: Text('Your Cart (${cartProv.itemCount} items)'),
        actions: [
          TextButton(
            onPressed: () => cartProv.clearCart(),
            child: const Text('Clear', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
      body: Column(
        children: [
          // Free Delivery Progress Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppTheme.goldSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      cartProv.subtotal >= AppConstants.freeDeliveryAmount
                          ? '🎉 You unlocked FREE Home Delivery!'
                          : 'Add ${Formatters.formatInr(cartProv.amountNeededForFreeDelivery)} more for FREE Delivery',
                      style: const TextStyle(
                        color: AppTheme.royalBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                    const Text(
                      'Goal: ₹799',
                      style: TextStyle(color: AppTheme.goldDark, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: cartProv.freeDeliveryProgress,
                  backgroundColor: Colors.white,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.saffronGold),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),

          // Items List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cartProv.itemsList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = cartProv.itemsList[index];

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child: Image.network(
                            item.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppTheme.royalBlueSoft,
                              child: const Icon(Icons.cake, color: AppTheme.royalBlue),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.textMain,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              item.weight,
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.formatInr(item.lineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Stepper
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.canvas,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove, size: 16),
                              onPressed: () => cartProv.updateQuantity(item.id, item.quantity - 1),
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                            ),
                            Text(
                              '${item.quantity}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add, size: 16),
                              onPressed: () => cartProv.updateQuantity(item.id, item.quantity + 1),
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Coupon Applicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponController,
                    decoration: InputDecoration(
                      hintText: 'Coupon Code (e.g. FESTIVE15)',
                      hintStyle: const TextStyle(fontSize: 12),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      suffixIcon: cartProv.couponCode != null
                          ? IconButton(
                              tooltip: 'Remove coupon',
                              icon: const Icon(Icons.close, color: AppTheme.success, size: 18),
                              onPressed: () {
                                _couponController.clear();
                                cartProv.removeCoupon();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.royalBlueSoft,
                    foregroundColor: AppTheme.royalBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: () async {
                    final code = _couponController.text.trim();
                    if (code.isNotEmpty) {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await cartProv.applyCoupon(code);
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(ok ? 'Coupon $code applied!' : (cartProv.error ?? 'Invalid coupon code')),
                          backgroundColor: ok ? AppTheme.royalBlue : AppTheme.error,
                        ),
                      );
                    }
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
          ),

          // Bill Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.borderLight)),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal', style: TextStyle(color: AppTheme.textMuted)),
                      Text(Formatters.formatInr(cartProv.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  if (cartProv.discountAmount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Promo Discount (${cartProv.couponCode})', style: const TextStyle(color: AppTheme.success)),
                        Text('- ${Formatters.formatInr(cartProv.discountAmount)}',
                            style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('GST (5%)', style: TextStyle(color: AppTheme.textMuted)),
                      Text(Formatters.formatInr(cartProv.tax), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Delivery Fee', style: TextStyle(color: AppTheme.textMuted)),
                      Text(
                        cartProv.deliveryFee == 0 ? 'FREE' : Formatters.formatInr(cartProv.deliveryFee),
                        style: TextStyle(
                          color: cartProv.deliveryFee == 0 ? AppTheme.success : AppTheme.textMain,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.royalBlue)),
                      Text(
                        Formatters.formatInr(cartProv.total),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CustomButton(
                    label: 'Proceed to Checkout',
                    icon: Icons.arrow_forward,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
