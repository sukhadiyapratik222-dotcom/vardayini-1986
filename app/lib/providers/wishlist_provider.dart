import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';

class WishlistProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  final List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  String? _error;

  List<Map<String, dynamic>> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get count => _items.length;

  bool isWishlisted(int productId) {
    return _items.any((e) {
      final pid = (e['productId'] as num?)?.toInt() ??
          (e['product_id'] as num?)?.toInt() ??
          (e['product'] is Map ? (e['product']['id'] as num?)?.toInt() : null);
      return pid == productId;
    });
  }

  Future<void> fetchWishlist() async {
    final token = await _api.getToken();
    if (token == null || token.isEmpty) {
      _items.clear();
      notifyListeners();
      return;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.getWishlist();
      if (res['items'] is List) {
        _items
          ..clear()
          ..addAll((res['items'] as List<dynamic>)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e)));
      } else if (res['error'] != null) {
        _error = res['error'].toString();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggle(ProductModel product) async {
    final token = await _api.getToken();
    if (token == null || token.isEmpty) {
      _error = 'Please login to save favourites to your wishlist.';
      notifyListeners();
      return false;
    }

    _error = null;
    try {
      final res = await _api.toggleWishlist(product.id);
      if (res['error'] == null) {
        await fetchWishlist();
        return true;
      }
      _error = res['error'].toString();
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
    return false;
  }

  Future<bool> removeProduct(int productId) async {
    try {
      final res = await _api.removeWishlistItem(productId);
      if (res['error'] == null) {
        _items.removeWhere((e) =>
            ((e['productId'] as num?)?.toInt() ?? (e['product_id'] as num?)?.toInt()) == productId);
        notifyListeners();
        return true;
      }
      _error = res['error'].toString();
    } catch (e) {
      _error = e.toString();
    }
    return false;
  }

  void clearLocal() {
    _items.clear();
    _error = null;
    notifyListeners();
  }
}
