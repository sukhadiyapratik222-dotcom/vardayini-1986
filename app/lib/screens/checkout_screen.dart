import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'order_success_screen.dart';
import 'order_tracking_screen.dart';
import 'payment_processing_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _api = ApiService();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _pincodeController;
  late TextEditingController _cityController;

  String _fulfillmentType = 'delivery';
  String _deliverySlot = 'Evening (4pm - 8pm)';
  String _paymentMethod = 'cod';

  int _selectedStoreId = 0;
  late String _pickupDate;
  String? _pickupSlot;

  List<Map<String, dynamic>> _stores = [];
  bool _loadingStores = true;
  String? _storesError;

  List<Map<String, dynamic>> _savedAddresses = [];
  List<Map<String, dynamic>> _pickupSlots = [];
  bool _loadingSlots = false;
  bool _isHoliday = false;
  String? _holidayMessage;

  bool _checkingPincode = false;
  Map<String, dynamic>? _pincodeResult;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _addressController = TextEditingController(text: user?.address ?? '');
    _cityController = TextEditingController(text: user?.city ?? 'Kalol');
    _pincodeController = TextEditingController(text: user?.pincode ?? '382721');

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _pickupDate =
        '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStores();
      _loadSavedAddresses();
      final pin = _pincodeController.text.trim();
      if (RegExp(r'^\d{6}$').hasMatch(pin)) {
        _checkPincode(pin);
      }
    });
  }

  Future<void> _loadStores() async {
    setState(() {
      _loadingStores = true;
      _storesError = null;
    });
    try {
      final res = await _api.getStores();
      if (res['stores'] is List) {
        final list = (res['stores'] as List)
            .whereType<Map>()
            .map((s) {
              final m = Map<String, dynamic>.from(s);
              m['id'] = (m['id'] as num?)?.toInt() ?? 0;
              return m;
            })
            .where((m) =>
                m['id'] > 0 &&
                m['isActive'] != false &&
                m['pickupEnabled'] != false)
            .toList();
        if (!mounted) return;
        setState(() {
          _stores = list;
          if (_stores.isNotEmpty &&
              !_stores.any((s) => s['id'] == _selectedStoreId)) {
            _selectedStoreId = _stores.first['id'] as int;
          }
          _loadingStores = false;
        });
        if (_selectedStoreId > 0) {
          _loadPickupSlots();
        }
        return;
      }
      _storesError =
          res['error']?.toString() ?? 'Could not load store branches.';
    } catch (e) {
      _storesError = e.toString();
    }
    if (mounted) {
      setState(() => _loadingStores = false);
    }
  }

  Future<void> _loadSavedAddresses() async {
    if (!mounted) return;
    if (!context.read<AuthProvider>().isAuthenticated) return;
    try {
      final res = await _api.getAddresses();
      if (res['addresses'] is List && mounted) {
        final list = (res['addresses'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        setState(() => _savedAddresses = list);
        if (list.isNotEmpty && _addressController.text.trim().isEmpty) {
          _applyAddress(list.first);
        }
      }
    } catch (_) {}
  }

  void _applyAddress(Map<String, dynamic> addr) {
    final fullName = addr['fullName']?.toString() ?? addr['name']?.toString();
    final phone = addr['phone']?.toString();
    final line1 = addr['line1']?.toString() ?? '';
    final city = addr['city']?.toString() ?? 'Kalol';
    final pin = addr['pincode']?.toString() ?? '';

    setState(() {
      if (fullName != null && fullName.isNotEmpty)
        _nameController.text = fullName;
      if (phone != null && phone.isNotEmpty) _phoneController.text = phone;
      if (line1.isNotEmpty) _addressController.text = line1;
      if (city.isNotEmpty) _cityController.text = city;
      if (pin.isNotEmpty) _pincodeController.text = pin;
    });
    if (RegExp(r'^\d{6}$').hasMatch(pin.trim())) {
      _checkPincode(pin.trim());
    }
  }

  Future<void> _checkPincode(String pin) async {
    final clean = pin.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(clean)) return;
    setState(() => _checkingPincode = true);
    try {
      final res = await _api.checkPincode(clean);
      if (!mounted) return;
      final cartProv = context.read<CartProvider>();
      if (res['isDeliverable'] == true && res['deliveryCharge'] is num) {
        cartProv
            .setPincodeDeliveryFee((res['deliveryCharge'] as num).toDouble());
      } else {
        cartProv.setPincodeDeliveryFee(null);
      }
      setState(() {
        _pincodeResult = res;
        _checkingPincode = false;
      });
    } catch (_) {
      if (mounted) setState(() => _checkingPincode = false);
    }
  }

  Future<void> _loadPickupSlots() async {
    if (_selectedStoreId <= 0) return;
    setState(() => _loadingSlots = true);
    try {
      final res = await _api.getStoreSlots(
          storeId: _selectedStoreId, date: _pickupDate);
      if (!mounted) return;
      final rawSlots = (res['slots'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final available =
          rawSlots.where((s) => s['isAvailable'] == true).toList();
      setState(() {
        _isHoliday = res['isHoliday'] == true;
        _holidayMessage = res['holidayMessage']?.toString();
        _pickupSlots = rawSlots;
        if (available.isNotEmpty) {
          if (_pickupSlot == null ||
              !available.any((s) => s['slot'] == _pickupSlot)) {
            _pickupSlot = available.first['slot']?.toString();
          }
        } else {
          _pickupSlot = null;
        }
        _loadingSlots = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSlots = false);
    }
  }

  Future<String?> _promptOrderOtp(String phone, String? devOtp) async {
    final otpCtrl = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Mobile Number'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter the 6-digit OTP sent to $phone to confirm your order:'),
            if (devOtp != null) ...[
              const SizedBox(height: 6),
              Text('Dev OTP: $devOtp',
                  style:
                      const TextStyle(fontSize: 12, color: AppTheme.success)),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(labelText: '6-Digit OTP'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.royalBlue,
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, otpCtrl.text.trim()),
            child: const Text('Verify & Place Order'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _pincodeController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirmOrder() async {
    final cartProv = context.read<CartProvider>();
    final authProv = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (cartProv.isEmpty || cartProv.subtotal <= 0) {
      messenger.showSnackBar(
        const SnackBar(
          content:
              Text('Your cart is empty. Please add items before checking out.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final isPickup = _fulfillmentType == 'pickup';
    if (isPickup) {
      if (_stores.isEmpty || _selectedStoreId <= 0) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Please select an active pickup store branch.'),
            backgroundColor: AppTheme.error,
          ),
        );
        return;
      }
      if (_isHoliday || _pickupSlot == null || _pickupSlot!.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(_holidayMessage ??
                'No available pickup slots for the selected date.'),
            backgroundColor: AppTheme.error,
          ),
        );
        return;
      }
    } else if (_pincodeResult != null &&
        _pincodeResult!['isDeliverable'] == false) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_pincodeResult!['message']?.toString() ??
              'Pincode is not serviceable for delivery.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    // Validate fulfillment rules with backend (Haversine, holiday & slot checks)
    final valPayload = isPickup
        ? {
            'fulfillmentType': 'pickup',
            'storeId': _selectedStoreId > 0 ? _selectedStoreId : null,
            'pickupStoreId': _selectedStoreId > 0 ? _selectedStoreId : null,
            'pickupDate': _pickupDate,
            'pickupSlot': _pickupSlot,
          }
        : {
            'fulfillmentType': 'delivery',
            'pincode': _pincodeController.text.trim(),
            'deliverySlot': _deliverySlot,
            'subtotal': cartProv.subtotal,
          };
    final valRes = await _api.validateFulfillment(valPayload);
    if (!mounted) return;
    if (valRes['valid'] == false || valRes['success'] == false) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
              valRes['error']?.toString() ?? 'Fulfillment validation failed.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    final selectedStore = _stores.firstWhere(
      (s) => s['id'] == _selectedStoreId,
      orElse: () => _stores.isNotEmpty ? _stores.first : <String, dynamic>{},
    );

    final cleanPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    String? orderNum = await cartProv.placeOrder(
      name: _nameController.text.trim(),
      phone: cleanPhone,
      deliveryAddress: isPickup
          ? (selectedStore['address']?.toString() ?? '')
          : _addressController.text.trim(),
      fulfillmentType: _fulfillmentType,
      deliverySlot: isPickup ? (_pickupSlot ?? '') : _deliverySlot,
      paymentMethod: _paymentMethod,
      city: isPickup
          ? (selectedStore['city']?.toString() ?? 'Kalol')
          : _cityController.text.trim(),
      pincode: isPickup
          ? (selectedStore['pincode']?.toString() ?? '382721')
          : _pincodeController.text.trim(),
      pickupStoreId: isPickup ? _selectedStoreId : null,
      pickupDate: isPickup ? _pickupDate : null,
      pickupSlot: isPickup ? _pickupSlot : null,
    );

    // Handle mandatory OTP verification for unauthenticated production checkouts
    if (orderNum == null &&
        mounted &&
        (cartProv.error ?? '').toLowerCase().contains('otp')) {
      final otpRes = await _api.sendOtp(phone: cleanPhone, trigger: 'order');
      if (!mounted) return;
      if (otpRes['success'] == true) {
        final enteredOtp =
            await _promptOrderOtp(cleanPhone, otpRes['devOtp']?.toString());
        if (enteredOtp != null && enteredOtp.isNotEmpty && mounted) {
          orderNum = await cartProv.placeOrder(
            name: _nameController.text.trim(),
            phone: cleanPhone,
            deliveryAddress: isPickup
                ? (selectedStore['address']?.toString() ?? '')
                : _addressController.text.trim(),
            fulfillmentType: _fulfillmentType,
            deliverySlot: isPickup ? (_pickupSlot ?? '') : _deliverySlot,
            paymentMethod: _paymentMethod,
            city: isPickup
                ? (selectedStore['city']?.toString() ?? 'Kalol')
                : _cityController.text.trim(),
            pincode: isPickup
                ? (selectedStore['pincode']?.toString() ?? '382721')
                : _pincodeController.text.trim(),
            pickupStoreId: isPickup ? _selectedStoreId : null,
            pickupDate: isPickup ? _pickupDate : null,
            pickupSlot: isPickup ? _pickupSlot : null,
            otp: enteredOtp,
          );
        }
      }
    }

    if (!mounted) return;
    if (orderNum == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(cartProv.error ??
              'Could not place order. Please verify details.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    context.read<NotificationProvider>().fetchNotifications();

    final lastOrder = cartProv.lastPlacedOrder;
    final realOrderId = (lastOrder?['id'] as num?)?.toInt() ?? 0;
    final realTotal = (lastOrder?['total'] as num?)?.toDouble() ??
        (isPickup
            ? ((cartProv.subtotal - cartProv.discountAmount)
                    .clamp(0.0, double.infinity) +
                cartProv.tax)
            : cartProv.total);

    if (_paymentMethod != 'cod') {
      if (realOrderId > 0) {
        final payRes = await _api.createPayment(
          orderId: realOrderId,
          paymentMethod: _paymentMethod,
          amount: realTotal,
          userId: authProv.user?.id,
        );
        if (!mounted) return;
        if (payRes['success'] == true && payRes['payment'] is Map) {
          final pay = Map<String, dynamic>.from(payRes['payment'] as Map);
          navigator.pushReplacement(
            MaterialPageRoute(
              builder: (_) => PaymentProcessingScreen(
                orderId: realOrderId,
                orderNumber: orderNum!,
                paymentMethod: _paymentMethod,
                totalAmount: realTotal,
                fulfillmentType: _fulfillmentType,
                paymentId: (pay['paymentId'] as num?)?.toInt(),
                transactionId: pay['transactionId']?.toString(),
                signature: pay['signature']?.toString(),
              ),
            ),
          );
          return;
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text(payRes['error']?.toString() ??
                'Payment initiation failed. Pay from order details.'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
      navigator.pushReplacement(
        MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(orderNumber: orderNum!)),
      );
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(
            orderNumber: orderNum!,
            paymentMethod: _paymentMethod,
            totalAmount: realTotal,
            fulfillmentType: _fulfillmentType,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProv = context.watch<CartProvider>();
    final selectedStore = _stores.firstWhere(
      (s) => s['id'] == _selectedStoreId,
      orElse: () => _stores.isNotEmpty ? _stores.first : <String, dynamic>{},
    );

    if (cartProv.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.canvas,
        appBar: AppBar(title: const Text('Checkout & Delivery')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.remove_shopping_cart_outlined,
                    size: 64, color: AppTheme.textMuted),
                const SizedBox(height: 16),
                const Text(
                  'Your Cart is Empty',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.royalBlue),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please select your favorite mithai or farsan before proceeding to checkout.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Browse Sweets & Farsan',
                  icon: Icons.arrow_back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pickupTotal = (cartProv.subtotal - cartProv.discountAmount)
            .clamp(0.0, double.infinity) +
        cartProv.tax;
    final displayPayable =
        _fulfillmentType == 'pickup' ? pickupTotal : cartProv.total;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Checkout & Delivery')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Fulfillment Mode Toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.royalBlueSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _fulfillmentType = 'delivery'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _fulfillmentType == 'delivery'
                              ? AppTheme.royalBlue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            'Home Delivery 🚚',
                            style: TextStyle(
                              color: _fulfillmentType == 'delivery'
                                  ? Colors.white
                                  : AppTheme.royalBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _fulfillmentType = 'pickup');
                        _loadPickupSlots();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _fulfillmentType == 'pickup'
                              ? AppTheme.royalBlue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            'Store Pickup 🏪',
                            style: TextStyle(
                              color: _fulfillmentType == 'pickup'
                                  ? Colors.white
                                  : AppTheme.royalBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Pickup Branch Selection
            if (_fulfillmentType == 'pickup') ...[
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
                      'Select Pickup Store Branch *',
                      style: TextStyle(
                          color: AppTheme.royalBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    if (_loadingStores)
                      const Center(
                          child: Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator()))
                    else if (_stores.isEmpty)
                      Row(
                        children: [
                          Expanded(
                              child: Text(_storesError ??
                                  'No store outlets available')),
                          TextButton(
                              onPressed: _loadStores,
                              child: const Text('Retry')),
                        ],
                      )
                    else ...[
                      DropdownButtonFormField<int>(
                        initialValue:
                            _stores.any((s) => s['id'] == _selectedStoreId)
                                ? _selectedStoreId
                                : null,
                        isExpanded: true,
                        items: _stores.map((s) {
                          return DropdownMenuItem<int>(
                            value: s['id'] as int,
                            child: Text(
                              '${s['name']} (${s['city']})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedStoreId = val);
                            _loadPickupSlots();
                          }
                        },
                        decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.store, size: 20)),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.royalBlueSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 16, color: AppTheme.royalBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${selectedStore['address'] ?? ''}, ${selectedStore['city'] ?? ''} (${selectedStore['hours'] ?? '8 AM - 9 PM'})',
                                style: const TextStyle(
                                    fontSize: 11.5, color: AppTheme.royalBlue),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Saved Addresses Quick Picker (when logged in & delivery)
            if (_fulfillmentType == 'delivery' &&
                _savedAddresses.isNotEmpty) ...[
              const Text(
                'Saved Addresses',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.royalBlue),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _savedAddresses.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final a = _savedAddresses[i];
                    return ActionChip(
                      avatar: const Icon(Icons.location_on,
                          size: 16, color: AppTheme.royalBlue),
                      label: Text(
                          '${a['label'] ?? 'Address'} (${a['pincode'] ?? ''})'),
                      onPressed: () => _applyAddress(a),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Customer Contact / Address Details Card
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
                    _fulfillmentType == 'delivery'
                        ? 'Delivery Address & Contact'
                        : 'Pickup Customer Details',
                    style: const TextStyle(
                        color: AppTheme.royalBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Customer / Recipient Name *',
                      prefixIcon: Icon(Icons.person_outline, size: 20),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Please enter your name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: '10-Digit Mobile Number *',
                      prefixIcon: Icon(Icons.phone_outlined, size: 20),
                    ),
                    validator: (val) {
                      final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                        return 'Enter valid 10-digit Indian number';
                      }
                      return null;
                    },
                  ),
                  if (_fulfillmentType == 'delivery') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText:
                            'Delivery Address (Street, Area, Landmark) *',
                        prefixIcon: Icon(Icons.home_outlined, size: 20),
                      ),
                      validator: (val) => val == null || val.trim().length < 5
                          ? 'Enter complete street address'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cityController,
                            decoration: const InputDecoration(
                              labelText: 'City *',
                              prefixIcon: Icon(Icons.location_city, size: 20),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                    ? 'City is required'
                                    : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _pincodeController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            onChanged: (val) {
                              if (RegExp(r'^\d{6}$').hasMatch(val.trim())) {
                                _checkPincode(val.trim());
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Pincode *',
                              counterText: '',
                              prefixIcon:
                                  const Icon(Icons.pin_drop_outlined, size: 20),
                              suffixIcon: _checkingPincode
                                  ? const Padding(
                                      padding: EdgeInsets.all(10),
                                      child: SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2)),
                                    )
                                  : IconButton(
                                      icon: const Icon(Icons.search, size: 18),
                                      onPressed: () => _checkPincode(
                                          _pincodeController.text),
                                    ),
                            ),
                            validator: (val) => val == null ||
                                    !RegExp(r'^\d{6}$').hasMatch(val.trim())
                                ? 'Enter 6-digit pincode'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    if (_pincodeResult != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _pincodeResult!['isDeliverable'] == true
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _pincodeResult!['isDeliverable'] == true
                                ? Colors.green.shade200
                                : Colors.red.shade200,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _pincodeResult!['isDeliverable'] == true
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              size: 16,
                              color: _pincodeResult!['isDeliverable'] == true
                                  ? AppTheme.success
                                  : AppTheme.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _pincodeResult!['isDeliverable'] == true
                                    ? '${_pincodeResult!['city']} • ${_pincodeResult!['estimatedDeliveryTime'] ?? 'Available'}'
                                    : (_pincodeResult!['message']?.toString() ??
                                        'Pincode unserviceable'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color:
                                      _pincodeResult!['isDeliverable'] == true
                                          ? Colors.green.shade900
                                          : AppTheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Date & Time Slot Card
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
                    _fulfillmentType == 'pickup'
                        ? 'Pickup Date & Time Slot'
                        : 'Preferred Delivery Time Slot',
                    style: const TextStyle(
                        color: AppTheme.royalBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (_fulfillmentType == 'pickup') ...[
                    DropdownButtonFormField<String>(
                      initialValue: _pickupDate,
                      isExpanded: true,
                      items: [
                        DropdownMenuItem(
                          value:
                              '${DateTime.now().add(const Duration(days: 1)).year}-${DateTime.now().add(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${DateTime.now().add(const Duration(days: 1)).day.toString().padLeft(2, '0')}',
                          child: const Text('Tomorrow (Fresh Morning Batch)',
                              overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value:
                              '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
                          child: const Text('Today (Ready in 45 mins)',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _pickupDate = val);
                          _loadPickupSlots();
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Pickup Date *',
                        prefixIcon: Icon(Icons.calendar_today, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loadingSlots)
                      const Center(
                          child: Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator()))
                    else if (_isHoliday)
                      Text(
                        _holidayMessage ??
                            'Selected store is closed on this date.',
                        style: const TextStyle(
                            color: AppTheme.error, fontSize: 12.5),
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: _pickupSlot,
                        isExpanded: true,
                        items: _pickupSlots
                            .where((s) => s['isAvailable'] == true)
                            .map((s) {
                          final slotStr = s['slot'].toString();
                          final rem = s['remainingCapacity'] ?? '';
                          return DropdownMenuItem<String>(
                            value: slotStr,
                            child: Text('$slotStr ($rem left)',
                                overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _pickupSlot = val);
                        },
                        decoration: const InputDecoration(
                          labelText: 'Store Pickup Time Slot *',
                          prefixIcon: Icon(Icons.schedule, size: 20),
                        ),
                      ),
                  ] else ...[
                    DropdownButtonFormField<String>(
                      initialValue: _deliverySlot,
                      isExpanded: true,
                      isDense: true,
                      items: const [
                        DropdownMenuItem(
                          value: 'Morning Batch (8:00 AM – 11:30 AM)',
                          child: Text('Morning (8:00 AM – 11:30 AM)',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'Afternoon (12pm - 4pm)',
                          child: Text('Afternoon (12:00 PM – 4:00 PM)',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'Evening (4pm - 8pm)',
                          child: Text('Evening (5:00 PM – 8:00 PM)',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _deliverySlot = val);
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.schedule, size: 20),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Payment Mode
            Material(
              color: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppTheme.borderLight),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                          color: AppTheme.royalBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    _buildPaymentTile(
                      id: 'cod',
                      title: _fulfillmentType == 'pickup'
                          ? 'Pay at Store Counter'
                          : 'Cash on Delivery (COD)',
                      subtitle: _fulfillmentType == 'pickup'
                          ? 'Pay on pickup'
                          : 'Pay on arrival',
                      icon: Icons.payments_outlined,
                      badge: 'Zero Surcharge',
                    ),
                    _buildPaymentTile(
                      id: 'upi',
                      title: 'Instant UPI / GPay / PhonePe',
                      subtitle: 'Pay securely via UPI apps',
                      icon: Icons.qr_code_2,
                      badge: 'Fastest',
                    ),
                    _buildPaymentTile(
                      id: 'debit_card',
                      title: 'Debit / Credit Card',
                      subtitle: 'Visa, Mastercard, RuPay',
                      icon: Icons.credit_card,
                    ),
                    _buildPaymentTile(
                      id: 'net_banking',
                      title: 'Net Banking',
                      subtitle: 'All Indian banks supported',
                      icon: Icons.account_balance,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Order Bill Summary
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
                  const Text('Order Bill Summary',
                      style: TextStyle(
                          color: AppTheme.royalBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Items Subtotal',
                          style: TextStyle(color: AppTheme.textMuted)),
                      Text(Formatters.formatInr(cartProv.subtotal),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  if (cartProv.discountAmount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Promo Discount (${cartProv.couponCode})',
                            style: const TextStyle(color: AppTheme.success)),
                        Text(
                            '- ${Formatters.formatInr(cartProv.discountAmount)}',
                            style: const TextStyle(
                                color: AppTheme.success,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('GST (5%)',
                          style: TextStyle(color: AppTheme.textMuted)),
                      Text(Formatters.formatInr(cartProv.tax),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Delivery Fee',
                          style: TextStyle(color: AppTheme.textMuted)),
                      Text(
                        _fulfillmentType == 'pickup'
                            ? 'FREE (Store Pickup)'
                            : (cartProv.deliveryFee == 0
                                ? 'FREE'
                                : Formatters.formatInr(cartProv.deliveryFee)),
                        style: TextStyle(
                          color: (_fulfillmentType == 'pickup' ||
                                  cartProv.deliveryFee == 0)
                              ? AppTheme.success
                              : AppTheme.textMain,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Payable',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.royalBlue)),
                      Text(
                        Formatters.formatInr(displayPayable),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.royalBlue),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            CustomButton(
              label: 'Confirm Order',
              isLoading: cartProv.isPlacingOrder,
              onPressed: _handleConfirmOrder,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentTile({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    String? badge,
  }) {
    final isSelected = _paymentMethod == id;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.royalBlueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.royalBlue : AppTheme.borderLight,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppTheme.royalBlue : AppTheme.textMuted,
              size: 18,
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 20, color: AppTheme.royalBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color:
                          isSelected ? AppTheme.royalBlue : AppTheme.textMain,
                    ),
                  ),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textMuted)),
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.royalBlue.withValues(alpha: 0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppTheme.royalBlue : AppTheme.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
