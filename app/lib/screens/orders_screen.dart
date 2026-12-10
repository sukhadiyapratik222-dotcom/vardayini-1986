import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/order_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/empty_state.dart';
import 'login_screen.dart';
import 'order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _trackController = TextEditingController();
  List<OrderModel> _orders = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchOrders();
    });
  }

  @override
  void dispose() {
    _trackController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final combined = <String, OrderModel>{};

    final authProv = context.read<AuthProvider>();
    if (authProv.isAuthenticated) {
      // Authenticated users: server orders are the single source of truth
      try {
        final res = await _api.getOrders();
        final list = (res['orders'] ?? res['data']) as List<dynamic>?;
        if (list != null) {
          for (final item in list) {
            final ord = OrderModel.fromJson(item as Map<String, dynamic>);
            if (ord.orderNumber.isNotEmpty) {
              combined[ord.orderNumber] = ord;
            }
          }
        } else if (res['error'] != null) {
          _error = res['error'].toString();
        }
      } catch (e) {
        _error = e.toString();
      }

      // Only fill from local cache when offline/unreachable without overwriting live DB status
      if (combined.isEmpty) {
        try {
          final localList = await _api.getLocalOrders(userId: authProv.user?.id.toString());
          for (final item in localList) {
            final ord = OrderModel.fromJson(item);
            if (ord.orderNumber.isNotEmpty && !combined.containsKey(ord.orderNumber)) {
              combined[ord.orderNumber] = ord;
            }
          }
        } catch (_) {}
      }
    } else {
      // Guest user only: load local guest orders and refresh status via track endpoint
      try {
        final localList = await _api.getLocalOrders(userId: 'guest');
        for (final item in localList) {
          final ord = OrderModel.fromJson(item);
          if (ord.orderNumber.isNotEmpty) {
            combined[ord.orderNumber] = ord;
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      final list = combined.values.toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      setState(() {
        _orders = list;
        _isLoading = false;
      });
    }
  }

  void _onTrackSubmitted() {
    final query = _trackController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an Order ID to track.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(orderNumber: query),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: const Text('My Orders & Tracking'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Orders',
            onPressed: _fetchOrders,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchOrders,
        color: AppTheme.royalBlue,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Search / Track any Order Box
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
                    'Track Any Order by ID 🔍',
                    style: TextStyle(
                      color: AppTheme.royalBlue,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _trackController,
                          decoration: InputDecoration(
                            hintText: 'e.g. VSM-20261126-XXXX',
                            hintStyle: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                            prefixIcon: const Icon(Icons.receipt, size: 20, color: AppTheme.royalBlue),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppTheme.borderLight),
                            ),
                          ),
                          onSubmitted: (_) => _onTrackSubmitted(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _onTrackSubmitted,
                        child: const Text('Track', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(fontSize: 12, color: AppTheme.error))),
                    TextButton(onPressed: _fetchOrders, child: const Text('Retry')),
                  ],
                ),
              ),

            // Header for Past Orders
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Placed Orders (${_orders.length})',
                  style: const TextStyle(
                    color: AppTheme.royalBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!authProv.isAuthenticated)
                  TextButton.icon(
                    icon: const Icon(Icons.login, size: 16),
                    label: const Text('Sign in for all history', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                  ),
              ],
            ),

            const SizedBox(height: 10),

            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: AppTheme.royalBlue),
                ),
              )
            else if (_orders.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No Orders Found',
                message: 'You have not placed any orders yet, or entered order number above to track.',
                buttonText: 'Browse Sweets & Farsan',
                onButtonPressed: () => Navigator.of(context).pop(),
              )
            else
              ..._orders.map((order) {
                final isPickup = order.fulfillmentType.toLowerCase() == 'pickup';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OrderTrackingScreen(orderNumber: order.orderNumber),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      order.orderNumber,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.5,
                                        color: AppTheme.royalBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isPickup ? AppTheme.royalBlueSoft : Colors.amber.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isPickup ? '🏪 Store Pickup' : '🚚 Delivery',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isPickup ? AppTheme.royalBlue : Colors.amber.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppTheme.goldSoft,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    order.formattedStatus.toUpperCase(),
                                    style: const TextStyle(
                                      color: AppTheme.goldDark,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              order.createdAt.isNotEmpty
                                  ? 'Placed on: ${Formatters.formatDate(order.createdAt)}'
                                  : 'Recent Order',
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                            ),
                            if (order.items.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                '${order.items.length} items (${order.items.map((i) => i['productName'] ?? i['name'] ?? 'Mithai').take(2).join(', ')}${order.items.length > 2 ? '...' : ''})',
                                style: const TextStyle(color: AppTheme.textMain, fontSize: 12),
                              ),
                            ],
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Slot: ${order.deliverySlot}',
                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      Formatters.formatInr(order.totalAmount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppTheme.royalBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.chevron_right, size: 18, color: AppTheme.royalBlue),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
