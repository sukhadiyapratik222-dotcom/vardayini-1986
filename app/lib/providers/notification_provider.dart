import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CustomerNotificationModel {
  final int id;
  final bool isBroadcast;
  final String type;
  final String title;
  final String message;
  final String? orderNumber;
  final String? actionUrl;
  final bool isRead;
  final String createdAt;

  CustomerNotificationModel({
    required this.id,
    required this.isBroadcast,
    required this.type,
    required this.title,
    required this.message,
    this.orderNumber,
    this.actionUrl,
    required this.isRead,
    required this.createdAt,
  });

  factory CustomerNotificationModel.fromJson(Map<String, dynamic> json) {
    return CustomerNotificationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      isBroadcast: json['isBroadcast'] == true || json['userId'] == null,
      type: json['type']?.toString() ?? 'order_update',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? json['order_number']?.toString(),
      actionUrl: json['actionUrl']?.toString() ?? json['action_url']?.toString(),
      isRead: json['isRead'] == true || json['is_read'] == 1,
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '',
    );
  }
}

class NotificationProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<CustomerNotificationModel> _items = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _error;

  List<CustomerNotificationModel> get items => _items;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchNotifications() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.getNotifications();
      if (res['notifications'] is List) {
        _items = (res['notifications'] as List<dynamic>)
            .whereType<Map>()
            .map((e) => CustomerNotificationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _unreadCount = (res['unreadCount'] as num?)?.toInt() ??
            _items.where((n) => !n.isRead).length;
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

  Future<void> markAsRead(int id) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx < 0 || _items[idx].isRead) return;

    final token = await _api.getToken();
    if (token == null || token.isEmpty) return;

    await _api.markNotificationRead(notificationId: id);
    final old = _items[idx];
    _items[idx] = CustomerNotificationModel(
      id: old.id,
      isBroadcast: old.isBroadcast,
      type: old.type,
      title: old.title,
      message: old.message,
      orderNumber: old.orderNumber,
      actionUrl: old.actionUrl,
      isRead: true,
      createdAt: old.createdAt,
    );
    _unreadCount = _items.where((n) => !n.isRead).length;
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    final token = await _api.getToken();
    if (token == null || token.isEmpty) return;
    await _api.markNotificationRead(markAll: true);
    _items = _items
        .map((n) => CustomerNotificationModel(
              id: n.id,
              isBroadcast: n.isBroadcast,
              type: n.type,
              title: n.title,
              message: n.message,
              orderNumber: n.orderNumber,
              actionUrl: n.actionUrl,
              isRead: true,
              createdAt: n.createdAt,
            ))
        .toList();
    _unreadCount = 0;
    notifyListeners();
  }

  void clearLocal() {
    _items = _items.where((n) => n.isBroadcast).toList();
    _unreadCount = 0;
    notifyListeners();
  }
}
