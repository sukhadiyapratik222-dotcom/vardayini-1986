import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';

class ProductProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<ProductModel> _products = [];
  List<ProductModel> _bestsellers = [];
  List<ProductModel> _specialItems = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  int _totalProducts = 0;
  static const int _pageSize = 20;

  String? _error;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  String _currentSort = 'default';

  List<ProductModel> get products => _products;
  List<ProductModel> get bestsellers => _bestsellers;
  List<ProductModel> get specialItems => _specialItems;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  int get totalProducts => _totalProducts;
  String? get error => _error;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  String get currentSort => _currentSort;

  Future<void> fetchHomeProducts() async {
    _error = null;
    try {
      final res = await _api.getProducts(featured: true, page: 1, limit: 12);
      if (res['products'] is List) {
        final list = (res['products'] as List<dynamic>)
            .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
            .where((p) => p.isActive)
            .toList();
        _bestsellers = list.take(8).toList();
      } else if (res['error'] != null) {
        _error = res['error'].toString();
      }

      final allRes = await _api.getProducts(page: 1, limit: _pageSize);
      if (allRes['products'] is List) {
        final list = (allRes['products'] as List<dynamic>)
            .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
            .where((p) => p.isActive)
            .toList();
        _products = list;
        _currentPage = 1;
        final pag = allRes['pagination'];
        if (pag is Map) {
          _hasMore = pag['hasMore'] == true;
          _totalProducts = (pag['total'] as num?)?.toInt() ?? list.length;
        } else {
          _hasMore = false;
          _totalProducts = list.length;
        }
        _specialItems = _products.where((p) => (p.isSpecial || p.isBestseller) && p.isActive).take(8).toList();
        if (_bestsellers.isEmpty) {
          _bestsellers = _products.where((p) => p.isActive).take(8).toList();
        }
      } else if (allRes['error'] != null && _error == null) {
        _error = allRes['error'].toString();
      }
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> fetchProducts({String? category, String? search, String? sort}) async {
    _isLoading = true;
    _error = null;
    _currentPage = 1;
    _hasMore = true;
    if (category != null) _selectedCategory = category;
    if (search != null) _searchQuery = search;
    if (sort != null) _currentSort = sort;
    notifyListeners();

    try {
      final res = await _api.getProducts(
        category: _selectedCategory == 'all' ? null : _selectedCategory,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        sort: _currentSort == 'default' ? null : _currentSort,
        page: 1,
        limit: _pageSize,
      );

      if (res['products'] is List) {
        final list = (res['products'] as List<dynamic>)
            .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
            .where((p) => p.isActive)
            .toList();
        _products = list;

        final pag = res['pagination'];
        if (pag is Map) {
          _hasMore = pag['hasMore'] == true;
          _totalProducts = (pag['total'] as num?)?.toInt() ?? list.length;
        } else {
          _hasMore = false;
          _totalProducts = list.length;
        }

        if (_bestsellers.isEmpty && _selectedCategory == 'all' && _searchQuery.isEmpty) {
          _bestsellers = _products.where((p) => p.isBestseller && p.isActive).take(8).toList();
          if (_bestsellers.isEmpty) _bestsellers = _products.where((p) => p.isActive).take(8).toList();
        }
        if (_specialItems.isEmpty && _selectedCategory == 'all' && _searchQuery.isEmpty) {
          _specialItems = _products.where((p) => p.isSpecial && p.isActive).take(8).toList();
        }
      } else {
        _error = res['error']?.toString() ?? 'Failed to load products';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreProducts() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final res = await _api.getProducts(
        category: _selectedCategory == 'all' ? null : _selectedCategory,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        sort: _currentSort == 'default' ? null : _currentSort,
        page: nextPage,
        limit: _pageSize,
      );

      if (res['products'] is List) {
        final existingIds = _products.map((p) => p.id).toSet();
        final newItems = (res['products'] as List<dynamic>)
            .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
            .where((p) => p.isActive && !existingIds.contains(p.id))
            .toList();
        _products = [..._products, ...newItems];
        _currentPage = nextPage;
        final pag = res['pagination'];
        if (pag is Map) {
          _hasMore = pag['hasMore'] == true;
          _totalProducts = (pag['total'] as num?)?.toInt() ?? _products.length;
        } else {
          _hasMore = false;
        }
      } else {
        _hasMore = false;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void setCategory(String categorySlug) {
    _selectedCategory = categorySlug;
    fetchProducts();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    fetchProducts();
  }

  void setSort(String sort) {
    _currentSort = sort;
    fetchProducts();
  }
}
