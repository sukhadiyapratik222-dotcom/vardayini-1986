import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'order_success_screen.dart';
import 'payment_failed_screen.dart';

class PaymentProcessingScreen extends StatefulWidget {
  final int orderId;
  final String orderNumber;
  final String paymentMethod;
  final double totalAmount;
  final String fulfillmentType;
  final int? paymentId;
  final String? transactionId;
  final String? signature;

  const PaymentProcessingScreen({
    super.key,
    required this.orderId,
    required this.orderNumber,
    required this.paymentMethod,
    required this.totalAmount,
    required this.fulfillmentType,
    this.paymentId,
    this.transactionId,
    this.signature,
  });

  @override
  State<PaymentProcessingScreen> createState() => _PaymentProcessingScreenState();
}

class _PaymentProcessingScreenState extends State<PaymentProcessingScreen> {
  int _secondsRemaining = 45;
  Timer? _timer;
  bool _isProcessing = false;
  String _statusMessage = 'Connecting to secure payment gateway...';

  @override
  void initState() {
    super.initState();
    _startTimer();
    _initiateVerificationStep();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _handleFailure('Payment gateway session timed out.');
      }
    });
  }

  Future<void> _initiateVerificationStep() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() {
      _statusMessage = 'Waiting for bank confirmation & UPI token verification...';
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _verify(bool simulateSuccess) async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = simulateSuccess ? 'Verifying payment signature with server...' : 'Processing decline response...';
    });

    try {
      final res = await ApiService().verifyPayment(
        paymentId: widget.paymentId,
        transactionId: widget.transactionId,
        status: simulateSuccess ? 'Success' : 'Failed',
        signature: widget.signature,
        gatewayResponse: {
          'method': widget.paymentMethod,
          'mode': 'app_gateway_flow',
          'verifiedAt': DateTime.now().toIso8601String(),
        },
      );

      if (!mounted) return;

      if (simulateSuccess && res['success'] == true) {
        _timer?.cancel();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(
              orderNumber: widget.orderNumber,
              paymentMethod: widget.paymentMethod,
              totalAmount: widget.totalAmount,
              fulfillmentType: widget.fulfillmentType,
            ),
          ),
        );
      } else {
        _handleFailure(res['error'] ?? 'Transaction was declined by cardholder/bank.');
      }
    } catch (e) {
      _handleFailure(e.toString());
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _handleFailure(String error) {
    _timer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentFailedScreen(
          orderId: widget.orderId,
          orderNumber: widget.orderNumber,
          paymentMethod: widget.paymentMethod,
          totalAmount: widget.totalAmount,
          fulfillmentType: widget.fulfillmentType,
          transactionId: widget.transactionId,
          errorMessage: error,
        ),
      ),
    );
  }

  String _getMethodTitle(String m) {
    switch (m.toLowerCase()) {
      case 'upi':
        return 'UPI Payment Gateway';
      case 'gpay':
        return 'Google Pay (Tez UPI)';
      case 'phonepe':
        return 'PhonePe UPI';
      case 'paytm':
        return 'Paytm UPI';
      case 'debit_card':
        return 'Debit Card (3D Secure)';
      case 'credit_card':
        return 'Credit Card (3D Secure)';
      case 'net_banking':
        return 'Net Banking Portal';
      default:
        return 'Online Payment';
    }
  }

  @override
  Widget build(BuildContext context) {
    final methodTitle = _getMethodTitle(widget.paymentMethod);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: Text(methodTitle),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.royalBlueSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_outlined, size: 16, color: AppTheme.royalBlue),
                    const SizedBox(width: 6),
                    Text(
                      'Session expires in 00:${_secondsRemaining.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: AppTheme.royalBlue, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Payment Animation Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 56,
                      height: 56,
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.royalBlue),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      Formatters.formatInr(widget.totalAmount),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Paying Vardayini Sweet Mart for Order #${widget.orderNumber}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.royalBlueSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppTheme.royalBlue, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Transaction details card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Payment Channel', style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
                        Text(methodTitle, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.royalBlue)),
                      ],
                    ),
                    if (widget.transactionId != null) ...[
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Transaction Ref', style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
                          Text(widget.transactionId!, style: const TextStyle(fontSize: 12, fontFamily: 'monospace', fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              // Demo / Simulation Trigger Buttons
              CustomButton(
                label: 'Simulate Payment Success 💳',
                isLoading: _isProcessing,
                onPressed: () => _verify(true),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isProcessing ? null : () => _verify(false),
                  child: const Text('Simulate Bank Failure / Cancel'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
