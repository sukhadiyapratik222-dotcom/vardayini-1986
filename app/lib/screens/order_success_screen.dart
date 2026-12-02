import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'main_shell_screen.dart';
import 'order_tracking_screen.dart';

class OrderSuccessScreen extends StatelessWidget {
  final String orderNumber;
  final String paymentMethod;
  final double totalAmount;
  final String fulfillmentType;

  const OrderSuccessScreen({
    super.key,
    required this.orderNumber,
    this.paymentMethod = 'cod',
    this.totalAmount = 0.0,
    this.fulfillmentType = 'delivery',
  });

  @override
  Widget build(BuildContext context) {
    final isUpi = paymentMethod.toLowerCase() == 'upi';
    final isPickup = fulfillmentType.toLowerCase() == 'pickup';

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Success Badge
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: AppTheme.royalBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.check, color: AppTheme.saffronGold, size: 48),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Mithai Order Confirmed!',
                  style: TextStyle(
                    color: AppTheme.royalBlue,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Order #$orderNumber',
                  style: const TextStyle(
                    color: AppTheme.goldDark,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isPickup
                      ? 'Your order is placed for Store Pickup. Our halwais are preparing fresh batches for your collection time.'
                      : 'Our master halwais at Kalol Central Bhati Desk are packing your sweet confections with utmost hygiene and pure ghee aroma.',
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5, height: 1.4),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                // Payment Status Card
                if (isUpi) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.saffronGold.withValues(alpha: 0.5)),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.saffronGold.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.royalBlueSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.qr_code_2, color: AppTheme.royalBlue, size: 22),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Instant UPI / QR Payment',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppTheme.royalBlue,
                                ),
                              ),
                            ),
                            if (totalAmount > 0)
                              Text(
                                Formatters.formatInr(totalAmount),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.royalBlue,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Scan with any UPI App (GPay, PhonePe, Paytm, BHIM) or send to our official VPA:',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.royalBlueSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                AppConstants.upiVpa,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.royalBlue,
                                  fontSize: 13,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(const ClipboardData(text: AppConstants.upiVpa));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('UPI ID copied to clipboard! 📋'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppTheme.borderLight),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.copy, size: 13, color: AppTheme.royalBlue),
                                      SizedBox(width: 4),
                                      Text(
                                        'Copy',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.royalBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            Icon(Icons.verified, size: 14, color: AppTheme.success),
                            SizedBox(width: 6),
                            Text(
                              'Payee: ${AppConstants.upiPayeeName}',
                              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.payments_outlined, color: AppTheme.royalBlue, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isPickup ? 'Pay at Counter' : 'Cash on Delivery (COD)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppTheme.royalBlue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isPickup
                                    ? 'Pay via Cash, UPI or Card when collecting your fresh mithai box.'
                                    : 'Please keep exact cash or UPI scanner ready upon doorstep arrival.',
                                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                CustomButton(
                  label: 'Track Order Live 📦',
                  icon: Icons.local_shipping_outlined,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderTrackingScreen(orderNumber: orderNumber),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.royalBlue,
                    side: const BorderSide(color: AppTheme.borderLight),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const MainShellScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
