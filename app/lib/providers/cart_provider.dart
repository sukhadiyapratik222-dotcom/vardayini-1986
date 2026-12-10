import 'package:flutter/material.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class CartProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  final List<CartItemModel> _items = [];
  String? _couponCode;
  String? _couponLabel;
  double _discountAmount = 0.0;
  double _serverSubtotal = 0.0;
  double _serverTax = 0.0;
  double _serverDeliveryFee = 0.0;
  double _serverTotal = 0.0;
  double? _pincodeDeliveryFee;
  bool _isLoading = false;
  bool _isPlacingOrder = false;
  String? _error;
  Map<String, dynamic>? _lastPlacedOrder;

  List<CartItemModel> get itemsList => _items;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);
  bool get isEmpty => _items.isEmpty;
  bool get isLoading => _isLoading;
  bool get isPlacingOrder => _isPlacingOrder;
  String? get couponCode => _couponCode;
  String? get couponLabel => _couponLabel;
  String? get error => _error;
  Map<String, dynamic>? get lastPlacedOrder => _lastPlacedOrder;

  double get subtotal {
    if (_serverSubtotal > 0) return _serverSubtotal;
    return _items.fold(0.0, (sum, item) => sum + item.lineTotal);
  }

  double get discountAmount => _discountAmount;

  double get tax {
    if (_items.isEmpty || subtotal <= 0) return 0.0;
    if (_serverTax > 0) return _serverTax;
    final taxable = (subtotal - discountAmount).clamp(0.0, double.infinity);
    return (taxable * 0.05).roundToDouble();
  }

  double get deliveryFee {
    if (subtotal >= AppConstants.freeDeliveryAmount || subtotal == 0) return 0.0;
    if (_pincodeDeliveryFee != null) return _pincodeDeliveryFee!;
    if (_serverDeliveryFee > 0) return _serverDeliveryFee;
    return AppConstants.standardDeliveryFee;
  }

  double get total {
    if (_items.isEmpty || subtotal <= 0) return 0.0;
    if (_serverTotal > 0 && _pincodeDeliveryFee == null) return _serverTotal;
    return (subtotal - discountAmount).clamp(0.0, double.infinity) + tax + deliveryFee;
  }

  double get freeDeliveryProgress {
    if (subtotal >= AppConstants.freeDeliveryAmount) return 1.0;
    return (subtotal / AppConstants.freeDeliveryAmount).clamp(0.0, 1.0);
  }

  double get amountNeededForFreeDelivery =>
      (AppConstants.freeDeliveryAmount - subtotal).clamp(0.0, AppConstants.freeDeliveryAmount);

  void setPincodeDeliveryFee(double? charge) {
    _pincodeDeliveryFee = charge;
    notifyListeners();
  }

  void _applyCartResponse(Map<String, dynamic> res) {
    if (res['items'] is List) {
      _items
        ..clear()
        ..addAll((res['items'] as List<dynamic>)
            .map((item) => CartItemModel.fromLineJson(item as Map<String, dynamic>)));
    }
    final totals = res['totals'] as Map<String, dynamic>?;
    if (totals != null) {
      _serverSubtotal = (totals['subtotal'] as num?)?.toDouble() ?? 0.0;
      _discountAmount = (totals['discount'] as num?)?.toDouble() ?? 0.0;
      _serverTax = (totals['tax'] as num?)?.toDouble() ?? 0.0;
      _serverDeliveryFee = (totals['deliveryFee'] as num?)?.toDouble() ?? 0.0;
      _serverTotal = (totals['total'] as num?)?.toDouble() ?? 0.0;
    } else if (_items.isEmpty) {
      _serverSubtotal = 0.0;
      _discountAmount = 0.0;
      _serverTax = 0.0;
      _serverDeliveryFee = 0.0;
      _serverTotal = 0.0;
    }
    if (res.containsKey('couponCode')) {
      _couponCode = res['couponCode']?.toString();
      _couponLabel = res['couponLabel']?.toString();
    }
  }

  Future<void> fetchCart() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.getCart();
      if (res['error'] != null) {
        _error = res['error'].toString();
      } else {
        _applyCartResponse(res);
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addItem(ProductModel product, ProductVariantModel variant, {int quantity = 1}) async {
    _error = null;

    // Guard: reject silently with error if product is inactive
    if (!product.isActive) {
      _error = 'This product is currently unavailable.';
      notifyListeners();
      return false;
    }
    if (variant.stock <= 0) {
      _error = 'Selected variant is out of stock.';
      notifyListeners();
      return false;
    }

    try {
      final res = await _api.addToCart(variantId: variant.id, quantity: quantity);
      if (res['ok'] == true || res['items'] != null) {
        if (res['items'] is List) {
          _applyCartResponse(res);
        } else {
          await fetchCart();
        }
        notifyListeners();
        return true;
      }
      _error = res['error']?.toString() ?? 'Could not add item to cart';
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
    return false;
  }

  Future<void> updateQuantity(int itemId, int newQuantity) async {
    _error = null;
    try {
      final res = newQuantity <= 0
          ? await _api.removeCartItem(itemId: itemId)
          : await _api.updateCartItem(itemId: itemId, quantity: newQuantity);
      if (res['error'] != null) {
        _error = res['error'].toString();
      } else if (res['items'] is List) {
        _applyCartResponse(res);
        notifyListeners();
        return;
      }
      await fetchCart();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> removeItem(int itemId) async {
    await updateQuantity(itemId, 0);
  }

  Future<bool> applyCoupon(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) return false;
    _error = null;

    try {
      final res = await _api.applyCoupon(cleanCode);
      if (res['error'] == null && (res['couponCode'] != null || res['totals'] != null)) {
        _applyCartResponse(res);
        notifyListeners();
        return true;
      }
      _error = res['error']?.toString() ?? 'Invalid or ineligible coupon code.';
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
    return false;
  }

  Future<void> removeCoupon() async {
    _error = null;
    try {
      final res = await _api.applyCoupon('');
      if (res['error'] == null) {
        _applyCartResponse(res);
      }
    } catch (_) {}
    _couponCode = null;
    _couponLabel = null;
    _discountAmount = 0.0;
    await _api.setCouponCode(null);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _couponCode = null;
    _couponLabel = null;
    _discountAmount = 0.0;
    _serverSubtotal = 0.0;
    _serverTax = 0.0;
    _serverDeliveryFee = 0.0;
    _serverTotal = 0.0;
    _pincodeDeliveryFee = null;
    _api.setCouponCode(null);
    notifyListeners();
  }

  Future<String?> placeOrder({
    required String name,
    required String phone,
    required String deliveryAddress,
    String fulfillmentType = 'delivery',
    String deliverySlot = 'Morning Batch (8:00 AM – 11:30 AM)',
    String paymentMethod = 'cod',
    String city = 'Kalol',
    String state = 'Gujarat',
    String pincode = '382721',
    int? pickupStoreId,
    String? pickupDate,
    String? pickupSlot,
    String? otp,
    String? otpProof,
    bool saveAddressToAccount = true,
  }) async {
    if (_items.isEmpty || subtotal <= 0) {
      _error = 'Your cart is empty. Please add items before placing an order.';
      notifyListeners();
      return null;
    }

    _isPlacingOrder = true;
    _error = null;
    _lastPlacedOrder = null;
    notifyListeners();

    try {
      // Ensure server cart holds items without duplicating already-synced quantities
      final serverCart = await _api.getCart();
      final serverItems = serverCart['items'];
      if (serverItems is! List || serverItems.isEmpty) {
        for (final item in _items) {
          final addRes = await _api.addToCart(variantId: item.variantId, quantity: item.quantity);
          if (addRes['error'] != null) {
            _error = addRes['error'].toString();
            _isPlacingOrder = false;
            notifyListeners();
            return null;
          }
        }
      }

      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final defaultDate =
          '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}-${tomorrow.day.toString().padLeft(2, '0')}';
      final effectiveStoreId = (pickupStoreId != null && pickupStoreId > 0) ? pickupStoreId : 1;
      final safeLine1 = deliveryAddress.trim();

      final payload = fulfillmentType == 'pickup'
          ? {
              'name': name.trim(),
              'phone': phone.trim(),
              'fulfillmentType': 'pickup',
              'pickupStoreId': effectiveStoreId,
              'pickupDate': (pickupDate != null && pickupDate.isNotEmpty) ? pickupDate : defaultDate,
              'pickupSlot': pickupSlot ?? '',
              'paymentMethod': paymentMethod,
              if (_couponCode != null && _couponCode!.isNotEmpty) 'couponCode': _couponCode,
              if (otp != null && otp.isNotEmpty) 'otp': otp,
              if (otpProof != null && otpProof.isNotEmpty) 'otpProof': otpProof,
            }
          : {
              'name': name.trim(),
              'phone': phone.trim(),
              'fulfillmentType': 'delivery',
              'deliverySlot': deliverySlot,
              'paymentMethod': paymentMethod,
              'line1': safeLine1,
              'city': city.trim().isNotEmpty ? city.trim() : 'Kalol',
              'state': state.trim().isNotEmpty ? state.trim() : 'Gujarat',
              'pincode': pincode.trim(),
              'saveAddressToAccount': saveAddressToAccount,
              if (_couponCode != null && _couponCode!.isNotEmpty) 'couponCode': _couponCode,
              if (otp != null && otp.isNotEmpty) 'otp': otp,
              if (otpProof != null && otpProof.isNotEmpty) 'otpProof': otpProof,
            };

      final res = await _api.createOrder(payload);
      if (res['order'] != null) {
        final orderObj = Map<String, dynamic>.from(res['order'] as Map);
        if (res['guestToken'] != null) {
          orderObj['guestToken'] = res['guestToken'];
        }
        _lastPlacedOrder = orderObj;
        final orderNumber = (orderObj['orderNumber'] ?? orderObj['order_number'] ?? '').toString();
        if (orderNumber.isNotEmpty) {
          await _api.saveLocalOrder(orderObj);
          clearCart();
          _isPlacingOrder = false;
          notifyListeners();
          return orderNumber;
        }
      }

      _error = res['error']?.toString() ?? 'Could not place order. Please verify your details and try again.';
    } catch (e) {
      _error = e.toString();
    } finally {
      _isPlacingOrder = false;
      notifyListeners();
    }
    return null;
  }
}
