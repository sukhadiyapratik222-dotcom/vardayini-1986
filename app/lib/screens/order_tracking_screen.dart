import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/empty_state.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderNumber;

  const OrderTrackingScreen({super.key, this.orderNumber = ''});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  bool _isMutating = false;
  String _effectiveOrderNumber = '';
  Map<String, dynamic>? _serverData;
  Map<String, dynamic>? _localData;

  @override
  void initState() {
    super.initState();
    _effectiveOrderNumber = widget.orderNumber.trim();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _isLoading = true;
    });

    // 1. Resolve orderNumber if empty by fetching the most recent local order
    if (_effectiveOrderNumber.isEmpty) {
      try {
        final localOrders = await _api.getLocalOrders();
        if (localOrders.isNotEmpty) {
          _effectiveOrderNumber = localOrders.first['orderNumber']?.toString() ?? '';
        }
      } catch (_) {}
    }

    // 2. Check user-scoped local order cache first
    try {
      final localOrders = await _api.getLocalOrders();
      _localData = localOrders.cast<Map<String, dynamic>?>().firstWhere(
            (o) => o?['orderNumber'] == _effectiveOrderNumber,
            orElse: () => null,
          );
    } catch (_) {}

    // 3. Fetch live server order tracking from /api/orders/track
    if (_effectiveOrderNumber.isNotEmpty) {
      try {
        final res = await _api.trackOrder(_effectiveOrderNumber);
        if (mounted) {
          if (res['success'] == true && res['order'] != null) {
            setState(() {
              _serverData = res['order'] as Map<String, dynamic>;
              _isLoading = false;
            });
            return;
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.canvas,
        appBar: AppBar(title: Text('Track #${_effectiveOrderNumber.isNotEmpty ? _effectiveOrderNumber : widget.orderNumber}')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.royalBlue),
              SizedBox(height: 16),
              Text(
                'Fetching live kitchen & dispatch status...',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    final data = _serverData ?? _localData;
    if (data == null) {
      return Scaffold(
        backgroundColor: AppTheme.canvas,
        appBar: AppBar(title: const Text('Track Order')),
        body: EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Order Not Found',
          message: 'No record found for "${_effectiveOrderNumber.isNotEmpty ? _effectiveOrderNumber : widget.orderNumber}". Please double-check your Order ID.',
          buttonText: 'Try Another Order',
          onButtonPressed: () => Navigator.of(context).pop(),
        ),
      );
    }

    final status = (data['status'] ?? 'confirmed').toString().toLowerCase();
    final isPickup = (data['fulfillmentType'] ?? '').toString().toLowerCase() == 'pickup';
    final total = (data['total'] as num?)?.toDouble() ?? 0.0;
    final subtotal = (data['subtotal'] as num?)?.toDouble() ?? total;
    final tax = (data['tax'] as num?)?.toDouble() ?? 0.0;
    final deliveryFee = (data['deliveryFee'] as num?)?.toDouble() ?? 0.0;
    final discount = (data['discount'] as num?)?.toDouble() ?? 0.0;
    final pickupDetails = data['pickupDetails'] as Map<String, dynamic>?;
    final rawPickupOtp = data['pickupOtp'] ?? pickupDetails?['pickupOtp'];
    final pickupOtp = (rawPickupOtp != null && rawPickupOtp.toString().trim().isNotEmpty)
        ? rawPickupOtp.toString().trim()
        : null;
    final estimatedReadyAt = data['estimatedReadyAt']?.toString() ?? pickupDetails?['estimatedReadyAt']?.toString();
    final courierName = data['courierName']?.toString();
    final trackingNumber = data['trackingNumber']?.toString();
    final returnStatus = data['returnStatus']?.toString();
    final items = (data['items'] as List<dynamic>?) ?? [];
    final timeline = (data['timeline'] as List<dynamic>?) ?? [];
    final canCancel = ['pending', 'confirmed', 'preparing'].contains(status);
    final canReturn = ['delivered', 'picked_up'].contains(status) && (returnStatus == null || returnStatus.isEmpty);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: Text('Order #${_effectiveOrderNumber.isNotEmpty ? _effectiveOrderNumber : widget.orderNumber}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Status',
            onPressed: _fetchDetails,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDetails,
        color: AppTheme.royalBlue,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Status Header Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF071C54), AppTheme.royalBlue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.saffronGold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _getStatusTitle(status).toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.royalBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: widget.orderNumber));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Order number copied to clipboard!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Text(
                              widget.orderNumber,
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.copy, color: Colors.white70, size: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _getStatusDescription(status, isPickup),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.verified, color: AppTheme.saffronGold, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '100% Shuddh Desi Ghee · FSSAI Certified Kitchen',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Pickup / Delivery Information
            if (isPickup) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.storefront, color: AppTheme.royalBlue, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Store Pickup Desk',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.royalBlue),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    // Pickup OTP Banner (only when issued by backend)
                    if (pickupOtp != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.saffronGold.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Express Counter OTP', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                SizedBox(height: 2),
                                Text('Show this OTP at collection desk', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                              ],
                            ),
                            Text(
                              pickupOtp,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: AppTheme.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      pickupDetails?['storeName'] ?? 'Vardayini Sweet Mart',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pickupDetails?['storeAddress'] ?? 'Kalol Flagship Outlet',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pickup Date: ${pickupDetails?['pickupDate'] ?? data['pickupDate'] ?? '-'} · Slot: ${pickupDetails?['pickupSlot'] ?? data['deliverySlot'] ?? '-'}',
                      style: const TextStyle(color: AppTheme.royalBlue, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    if (estimatedReadyAt != null && estimatedReadyAt.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Estimated Ready Time: $estimatedReadyAt',
                        style: const TextStyle(color: AppTheme.success, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.local_shipping_outlined, color: AppTheme.royalBlue, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Home Delivery Address',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.royalBlue),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      data['recipientName'] ?? 'Valued Patron',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data['address'] ?? 'Station Road, Kalol',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Fresh Batch Slot: ${data['deliverySlot'] ?? 'Morning Batch (8:00 AM – 11:30 AM)'}',
                      style: const TextStyle(color: AppTheme.royalBlue, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Live Kitchen & Delivery Timeline
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Journey',
                    style: TextStyle(color: AppTheme.royalBlue, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (timeline.isNotEmpty)
                    ...timeline.map((step) {
                      final title = step['title']?.toString() ?? '';
                      final desc = step['description']?.toString() ?? '';
                      final completed = step['completed'] == true;
                      final current = step['current'] == true;
                      final time = step['time']?.toString() ?? '';
                      return _buildTimelineItem(
                        title: title,
                        desc: desc,
                        time: time,
                        isDone: completed,
                        isCurrent: current,
                      );
                    })
                  else ...[
                    _buildTimelineItem(
                      title: 'Order Placed & Confirmed',
                      desc: 'Kitchen has registered your order and begun batch scheduling.',
                      time: 'Confirmed',
                      isDone: true,
                      isCurrent: status == 'confirmed',
                    ),
                    _buildTimelineItem(
                      title: 'Fresh Kitchen Preparation',
                      desc: 'Halwais are crafting and weighing your sweets in pure ghee.',
                      time: 'In Bhati',
                      isDone: status == 'preparing' || status == 'ready_for_pickup' || status == 'delivered',
                      isCurrent: status == 'preparing',
                    ),
                    _buildTimelineItem(
                      title: isPickup ? 'Ready for Counter Pickup' : 'Dispatched with Delivery Partner',
                      desc: isPickup
                          ? 'Box sealed and stored in hygiene counter for collection.'
                          : 'Rider is on the way with your insulated sweet parcel.',
                      time: isPickup ? 'At Counter' : 'En Route',
                      isDone: status == 'ready_for_pickup' || status == 'delivered',
                      isCurrent: status == 'ready_for_pickup',
                    ),
                    _buildTimelineItem(
                      title: isPickup ? 'Collected by Customer' : 'Delivered with Sweet Smiles',
                      desc: 'Enjoy your fresh Kalol mithai and farsan!',
                      time: 'Final Step',
                      isDone: status == 'delivered',
                      isCurrent: status == 'delivered',
                      isLast: true,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Ordered Items List
            if (items.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Items in this Order (${items.length})',
                      style: const TextStyle(color: AppTheme.royalBlue, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 20),
                    ...items.map((item) {
                      final name = item['productName'] ?? item['name'] ?? 'Mithai';
                      final weight = item['variantWeight'] ?? item['weight'] ?? '250 g';
                      final price = (item['unitPrice'] as num?)?.toDouble() ??
                          (item['price'] as num?)?.toDouble() ??
                          0.0;
                      final qty = (item['quantity'] as num?)?.toInt() ?? 1;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$weight × $qty',
                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              Formatters.formatInr(price * qty),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Bill Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment & Bill Summary',
                      style: TextStyle(color: AppTheme.royalBlue, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Items Subtotal', style: TextStyle(color: AppTheme.textMuted)),
                      Text(Formatters.formatInr(subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  if (discount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Discount Savings', style: TextStyle(color: AppTheme.success)),
                        Text('- ${Formatters.formatInr(discount)}',
                            style: const TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                  if (tax > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('GST (5%)', style: TextStyle(color: AppTheme.textMuted)),
                        Text(Formatters.formatInr(tax), style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Delivery Fee', style: TextStyle(color: AppTheme.textMuted)),
                      Text(
                        deliveryFee == 0 ? 'FREE' : Formatters.formatInr(deliveryFee),
                        style: TextStyle(
                          color: deliveryFee == 0 ? AppTheme.success : AppTheme.textMain,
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
                        Formatters.formatInr(total),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.royalBlue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.royalBlueSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Payment Method', style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
                            Text(
                              (data['paymentMethod'] ?? 'cod').toString().toUpperCase(),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Payment Status', style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: (data['paymentStatus'] == 'paid' || data['paymentStatus'] == 'Success')
                                    ? Colors.green.shade100
                                    : (data['paymentStatus'] == 'refunded' || data['paymentStatus'] == 'Refunded')
                                    ? Colors.purple.shade100
                                    : (data['paymentStatus'] == 'failed' || data['paymentStatus'] == 'Failed')
                                    ? Colors.red.shade100
                                    : Colors.amber.shade100,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                (data['paymentStatus'] ?? 'pending').toString().toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: (data['paymentStatus'] == 'paid' || data['paymentStatus'] == 'Success')
                                      ? Colors.green.shade800
                                      : (data['paymentStatus'] == 'refunded' || data['paymentStatus'] == 'Refunded')
                                      ? Colors.purple.shade800
                                      : (data['paymentStatus'] == 'failed' || data['paymentStatus'] == 'Failed')
                                      ? Colors.red.shade800
                                      : Colors.amber.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (data['transactionId'] != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Transaction ID', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              Text(
                                data['transactionId'].toString(),
                                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                        if (courierName != null && courierName.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Courier', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              Text(
                                trackingNumber != null && trackingNumber.isNotEmpty
                                    ? '$courierName ($trackingNumber)'
                                    : courierName,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (canCancel || canReturn) ...[
              const SizedBox(height: 16),
              if (canCancel)
                OutlinedButton.icon(
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(_isMutating ? 'Processing...' : 'Cancel This Order'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _isMutating ? null : () => _showCancelDialog(data['orderNumber']?.toString() ?? _effectiveOrderNumber),
                ),
              if (canReturn)
                OutlinedButton.icon(
                  icon: const Icon(Icons.assignment_return_outlined, size: 18),
                  label: Text(_isMutating ? 'Submitting...' : 'Request 24h Return / Exchange'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.royalBlue,
                    side: const BorderSide(color: AppTheme.royalBlue),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _isMutating ? null : () => _showReturnDialog(data['orderNumber']?.toString() ?? _effectiveOrderNumber),
                ),
            ],

            const SizedBox(height: 16),

            // Kalol Bhati Helpline
            OutlinedButton.icon(
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Call Kalol Bhati Desk: +91 63521 19329'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.royalBlue,
                side: const BorderSide(color: AppTheme.royalBlue),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () {
                Clipboard.setData(const ClipboardData(text: '+916352119329'));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Helpline number copied: +91 63521 19329')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCancelDialog(String orderNum) async {
    final reasonCtrl = TextEditingController(text: 'Ordered by mistake');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Cancellation Reason'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Back')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isMutating = true);
    final res = await _api.cancelOrder(orderNum, reason: reasonCtrl.text.trim());
    if (!mounted) return;
    setState(() => _isMutating = false);
    if (res['success'] == true || res['order'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled successfully.'), backgroundColor: AppTheme.royalBlue),
      );
      _fetchDetails();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['error']?.toString() ?? 'Could not cancel order'), backgroundColor: AppTheme.error),
      );
    }
  }

  Future<void> _showReturnDialog(String orderNum) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('24-Hour Return / Exchange'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Issue / Reason (e.g. Damaged seal)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Submit Request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isMutating = true);
    final res = await _api.requestOrderReturn(
      orderNum,
      reason: reasonCtrl.text.trim().isEmpty ? 'Quality concern' : reasonCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isMutating = false);
    if (res['success'] == true || res['returnRequest'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Return request submitted!'), backgroundColor: AppTheme.success),
      );
      _fetchDetails();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['error']?.toString() ?? 'Return request failed'), backgroundColor: AppTheme.error),
      );
    }
  }

  Widget _buildTimelineItem({
    required String title,
    required String desc,
    required String time,
    required bool isDone,
    required bool isCurrent,
    bool isLast = false,
  }) {
    final color = isDone
        ? AppTheme.success
        : isCurrent
            ? AppTheme.royalBlue
            : AppTheme.textMuted.withValues(alpha: 0.4);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone || isCurrent ? color : Colors.transparent,
                  border: Border.all(color: color, width: 2),
                ),
                child: isDone
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : isCurrent
                        ? Container(
                            margin: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isDone ? AppTheme.success : AppTheme.borderLight,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: isCurrent || isDone ? AppTheme.textMain : AppTheme.textMuted,
                        ),
                      ),
                      if (time.isNotEmpty)
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 11,
                            color: isCurrent ? AppTheme.royalBlue : AppTheme.textMuted,
                            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted, height: 1.3),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusTitle(String status) {
    switch (status) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'preparing':
        return 'Fresh In Kitchen';
      case 'ready_for_pickup':
        return 'Ready At Counter';
      case 'dispatched':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Order Placed';
    }
  }

  String _getStatusDescription(String status, bool isPickup) {
    if (isPickup) {
      switch (status) {
        case 'confirmed':
          return 'Your order is confirmed and scheduled for fresh batch preparation.';
        case 'preparing':
          return 'Master halwais are frying, cooking, and sealing your confections in pure ghee.';
        case 'ready_for_pickup':
          return 'Your box is packaged and awaiting your collection at the store express counter!';
        case 'delivered':
          return 'Order has been successfully collected from the store counter.';
        default:
          return 'Order is being processed with highest hygiene and authenticity.';
      }
    } else {
      switch (status) {
        case 'confirmed':
          return 'Your order is confirmed and scheduled for fresh batch delivery.';
        case 'preparing':
          return 'Master halwais are preparing your pure ghee sweets at the central bhati.';
        case 'dispatched':
          return 'Your package is on its way with our trusted local delivery partner!';
        case 'delivered':
          return 'Delivered fresh to your doorstep. Shuddh Desi Ghee authentic taste.';
        default:
          return 'Order is being processed for dispatch.';
      }
    }
  }
}
