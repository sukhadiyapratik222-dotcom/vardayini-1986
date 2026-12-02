import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'order_success_screen.dart';

class PaymentFailedScreen extends StatefulWidget {
  final int orderId;
  final String orderNumber;
  final String paymentMethod;
  final double totalAmount;
  final String fulfillmentType;
  final String? transactionId;
  final String? errorMessage;

  const PaymentFailedScreen({
    super.key,
    required this.orderId,
    required this.orderNumber,
    required this.paymentMethod,
    required this.totalAmount,
    required this.fulfillmentType,
    this.transactionId,
    this.errorMessage,
  });

  @override
  State<PaymentFailedScreen> createState() => _PaymentFailedScreenState();
}

class _PaymentFailedScreenState extends State<PaymentFailedScreen> {
  bool _isSwitchingToCod = false;

  Future<void> _switchToCod() async {
    setState(() => _isSwitchingToCod = true);
    try {
      // Mark failed online txn and switch to COD
      await ApiService().createPayment(
        orderId: widget.orderId,
        paymentMethod: 'cod',
        amount: widget.totalAmount,
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(
            orderNumber: widget.orderNumber,
            paymentMethod: 'cod',
            totalAmount: widget.totalAmount,
            fulfillmentType: widget.fulfillmentType,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to switch to COD: $e'), backgroundColor: AppTheme.error),
      );
    } finally {
      if (mounted) setState(() => _isSwitchingToCod = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: const Text('Payment Status'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.cancel_outlined, color: AppTheme.error, size: 56),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Payment Incomplete',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
              ),
              const SizedBox(height: 8),
              Text(
                widget.errorMessage ?? 'Your payment attempt was cancelled or declined by the bank gateway.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  children: [
                    _buildRow('Order Number', widget.orderNumber),
                    const Divider(height: 18),
                    _buildRow('Amount Payable', Formatters.formatInr(widget.totalAmount)),
                    const Divider(height: 18),
                    _buildRow('Method Attempted', widget.paymentMethod.toUpperCase()),
                    if (widget.transactionId != null) ...[
                      const Divider(height: 18),
                      _buildRow('Transaction Ref', widget.transactionId!),
                    ],
                    const Divider(height: 18),
                    _buildRow('Status', 'Declined / Failed', isError: true),
                  ],
                ),
              ),
              const Spacer(),
              CustomButton(
                label: 'Retry Payment',
                icon: Icons.refresh,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: _isSwitchingToCod
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Switch to Cash on Delivery (COD)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.royalBlue,
                    side: const BorderSide(color: AppTheme.royalBlue),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isSwitchingToCod ? null : _switchToCod,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isError = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isError ? AppTheme.error : AppTheme.royalBlue,
            ),
          ),
        ),
      ],
    );
  }
}
