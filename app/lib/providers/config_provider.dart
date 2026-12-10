import 'package:flutter/material.dart';
import '../models/config_model.dart';
import '../models/banner_model.dart';
import '../models/category_model.dart';
import '../services/api_service.dart';

class ConfigProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  MobileConfigModel _config = MobileConfigModel.defaults();
  List<BannerModel> _banners = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  String? _error;

  MobileConfigModel get config => _config;
  MobileManagementConfig get mobileManagement => _config.mobileManagement;
  List<BannerModel> get banners => _banners;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isMaintenance => _config.maintenanceEnabled;

  Color get primaryColor => _config.primaryColorValue;
  Color get accentColor => _config.accentColorValue;
  Color get backgroundColor => _config.backgroundColorValue;

  Future<void> fetchConfig() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 1. Fetch UI Configuration (Banners, Announcements, Settings, Mobile Management)
      final uiRes = await _api.getUiConfig();
      if (uiRes.isNotEmpty && uiRes['error'] == null && uiRes['success'] != false) {
        _config = MobileConfigModel.fromJson(uiRes);
        _banners = _config.banners;
      } else if (uiRes['error'] != null) {
        _error = uiRes['error'].toString();
      }

      // 2. Fetch Catalog Categories
      final catRes = await _api.getCategories();
      if (catRes['categories'] is List) {
        final list = catRes['categories'] as List<dynamic>;
        _categories = list.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList();
      } else if (catRes['error'] != null && _error == null) {
        _error = catRes['error'].toString();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
