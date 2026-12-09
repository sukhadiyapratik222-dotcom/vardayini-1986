import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/app_config.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _authToken;
  String? _cartSessionId;
  String? _couponCode;
  VoidCallback? onSessionExpired;

  String? get appliedCouponCode => _couponCode;

  ApiService._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Auth & Cookie management interceptor
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await getToken();
          final sessionId = await getCartSessionId();
          final coupon = await getCouponCode();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          if (sessionId.isNotEmpty) {
            options.headers['x-cart-session-id'] = sessionId;
          }

          if (coupon != null && coupon.isNotEmpty) {
            options.headers['x-coupon-code'] = coupon;
          }

          // Build cookie header compatible with Next.js auth & cart (mobile native only)
          // On Web, browsers manage cookies natively and forbid manually setting the 'Cookie' header.
          if (!kIsWeb) {
            final cookies = <String>[];
            if (token != null && token.isNotEmpty) {
              cookies.add('vs_session=$token');
            }
            if (sessionId.isNotEmpty) {
              cookies.add('vs_cart=$sessionId');
            }
            if (cookies.isNotEmpty) {
              options.headers['Cookie'] = cookies.join('; ');
            }
          }

          return handler.next(options);
        },
      ),
    );

    // Logging interceptor only active in debug mode (disabled in release/production)
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          request: true,
          requestHeader: false,
          requestBody: true,
          responseHeader: false,
          responseBody: false,
          error: true,
          logPrint: (obj) => debugPrint('[Dio] $obj'),
        ),
      );
    }
  }

  // --- Auth Token & Session Management ---
  Future<String?> getToken() async {
    _authToken ??= await _storage.read(key: 'auth_token');
    return _authToken;
  }

  Future<void> setToken(String? token) async {
    _authToken = token;
    if (token == null) {
      await _storage.delete(key: 'auth_token');
    } else {
      await _storage.write(key: 'auth_token', value: token);
    }
  }

  Future<String> getCartSessionId() async {
    if (_cartSessionId != null && _cartSessionId!.isNotEmpty) {
      return _cartSessionId!;
    }
    String? storedId = await _storage.read(key: 'cart_session_id');
    if (storedId == null || storedId.isEmpty) {
      final rand = Random.secure();
      final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
      storedId = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await _storage.write(key: 'cart_session_id', value: storedId);
    }
    _cartSessionId = storedId;
    return storedId;
  }

  Future<String?> getCouponCode() async {
    _couponCode ??= await _storage.read(key: 'applied_coupon_code');
    return _couponCode;
  }

  Future<void> setCouponCode(String? code) async {
    final clean = code?.trim().toUpperCase();
    _couponCode = (clean == null || clean.isEmpty) ? null : clean;
    if (_couponCode == null) {
      await _storage.delete(key: 'applied_coupon_code');
    } else {
      await _storage.write(key: 'applied_coupon_code', value: _couponCode);
    }
  }

  Future<void> clearAuth() async {
    _authToken = null;
    _cartSessionId = null;
    _couponCode = null;
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'cached_user');
    await _storage.delete(key: 'cart_session_id');
    await _storage.delete(key: 'applied_coupon_code');
    await _storage.delete(key: 'local_placed_orders');
    try {
      final all = await _storage.readAll();
      for (final k in all.keys) {
        if (k.startsWith('local_placed_orders')) {
          await _storage.delete(key: k);
        }
      }
    } catch (_) {}
  }

  String _normalizeEndpoint(String endpoint) {
    if (endpoint.startsWith('http://') || endpoint.startsWith('https://')) {
      return endpoint;
    }
    var clean = endpoint.trim();
    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    if (clean.startsWith('api/')) {
      clean = clean.substring(4);
    }
    while (clean.startsWith('/')) {
      clean = clean.substring(1);
    }
    return clean;
  }

  // --- Generic REST Helpers ---
  Future<Map<String, dynamic>> get(String endpoint, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await dio.get(_normalizeEndpoint(endpoint), queryParameters: queryParameters);
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      } else if (response.data is List) {
        return {'data': response.data, 'success': true};
      }
      return {'data': response.data, 'success': true};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> post(String endpoint, dynamic data) async {
    try {
      final response = await dio.post(_normalizeEndpoint(endpoint), data: data);
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'data': response.data, 'success': true};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> put(String endpoint, dynamic data) async {
    try {
      final response = await dio.put(_normalizeEndpoint(endpoint), data: data);
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'data': response.data, 'success': true};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> patch(String endpoint, dynamic data) async {
    try {
      final response = await dio.patch(_normalizeEndpoint(endpoint), data: data);
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'data': response.data, 'success': true};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> delete(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await dio.delete(
        _normalizeEndpoint(endpoint),
        data: data,
        queryParameters: queryParameters,
      );
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'success': true};
    } on DioException catch (e) {
      return _handleDioError(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Map<String, dynamic> _handleDioError(DioException e) {
    if (e.response != null) {
      final statusCode = e.response?.statusCode;
      final reqPath = e.requestOptions.path;
      if (statusCode == 401 &&
          _authToken != null &&
          !reqPath.contains('auth/login') &&
          !reqPath.contains('auth/register') &&
          !reqPath.contains('auth/verify-otp') &&
          !reqPath.contains('auth/refresh')) {
        onSessionExpired?.call();
      }
      if (e.response?.data is Map<String, dynamic>) {
        final data = e.response!.data as Map<String, dynamic>;
        final msg = data['error'] ?? data['message'] ?? 'Request failed';
        return {'success': false, 'error': msg, 'status': statusCode};
      }
      if (statusCode == 404) {
        return {
          'success': false,
          'error': 'The requested endpoint was not found (HTTP 404). Please ensure the backend is running at ${AppConfig.serverHost}.',
          'status': 404,
        };
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return {
        'success': false,
        'error': 'Connection timed out. Please check if your backend server is reachable at ${AppConfig.serverHost}.',
        'isTimeout': true
      };
    }
    if (e.type == DioExceptionType.connectionError) {
      return {
        'success': false,
        'error': 'Unable to connect to Vardayini Sweets server at ${AppConfig.serverHost}. Please ensure the server is running and accessible from this device.',
        'isOffline': true
      };
    }
    return {'success': false, 'error': e.response?.statusMessage ?? 'Network error. Please verify server connection.'};
  }

  // --- Specific Backend Endpoints ---
  Future<Map<String, dynamic>> getUiConfig() => get('/ui-config');

  Future<Map<String, dynamic>> getCategories() => get('/categories');

  Future<Map<String, dynamic>> getProducts({
    String? category,
    String? search,
    bool? featured,
    String? sort,
    int? page,
    int? limit,
  }) {
    final params = <String, dynamic>{};
    if (category != null && category.isNotEmpty) params['category'] = category;
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (featured == true) params['featured'] = 'true';
    if (sort != null && sort.isNotEmpty) params['sort'] = sort;
    if (page != null && page > 0) params['page'] = page;
    if (limit != null && limit > 0) params['limit'] = limit;
    return get('/products', queryParameters: params);
  }

  Future<Map<String, dynamic>> getProductBySlug(String slug) => get('/products/$slug');

  Future<Map<String, dynamic>> getCart() => get('/cart');

  Future<Map<String, dynamic>> addToCart({required int variantId, int quantity = 1}) {
    return post('/cart', {
      'variantId': variantId,
      'productVariantId': variantId,
      'quantity': quantity,
    });
  }

  Future<Map<String, dynamic>> updateCartItem({required int itemId, required int quantity}) {
    return patch('/cart/$itemId', {'quantity': quantity});
  }

  Future<Map<String, dynamic>> removeCartItem({required int itemId}) {
    return delete('/cart/$itemId');
  }

  Future<Map<String, dynamic>> applyCoupon(String code) async {
    final res = await post('/cart/coupon', {'code': code});
    if (res['error'] == null) {
      await setCouponCode(res['couponCode']?.toString());
    }
    return res;
  }

  Future<Map<String, dynamic>> login({required String email, required String password}) async {
    final res = await post('/auth/login', {'email': email, 'password': password});
    if (res['success'] == true && res['token'] != null) {
      await setToken(res['token'].toString());
      if (res['user'] != null) {
        await _storage.write(key: 'cached_user', value: jsonEncode(res['user']));
      }
    }
    return res;
  }

  Future<Map<String, dynamic>> sendOtp({
    required String phone,
    String trigger = 'register',
    String? email,
  }) {
    return post('/auth/send-otp', {
      'phoneNumber': phone,
      'trigger': trigger,
      if (email != null && email.isNotEmpty) 'email': email,
    });
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otp,
    String trigger = 'login',
    String? otpProof,
  }) async {
    final res = await post('/auth/verify-otp', {
      'phoneNumber': phone,
      'userOtp': otp,
      'trigger': trigger,
      if (otpProof != null) 'otpProof': otpProof,
    });
    if (res['success'] == true && res['token'] != null) {
      await setToken(res['token'].toString());
      if (res['user'] != null) {
        await _storage.write(key: 'cached_user', value: jsonEncode(res['user']));
      }
    }
    return res;
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? otp,
    String? otpProof,
  }) async {
    final res = await post('/auth/register', {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      if (otp != null && otp.isNotEmpty) 'otp': otp,
      if (otpProof != null && otpProof.isNotEmpty) 'otpProof': otpProof,
    });
    if (res['success'] == true && res['token'] != null) {
      await setToken(res['token'].toString());
      if (res['user'] != null) {
        await _storage.write(key: 'cached_user', value: jsonEncode(res['user']));
      }
    }
    return res;
  }

  Future<Map<String, dynamic>> getMe() => get('/auth/me');

  Future<Map<String, dynamic>> refreshToken() async {
    final res = await post('/auth/refresh', {});
    if (res['success'] == true && res['token'] != null) {
      await setToken(res['token'].toString());
      if (res['user'] != null) {
        await _storage.write(key: 'cached_user', value: jsonEncode(res['user']));
      }
    }
    return res;
  }

  Future<Map<String, dynamic>> getProfile() => get('/account/profile');

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    final res = await put('/account/profile', payload);
    if (res['success'] == true && res['token'] != null) {
      await setToken(res['token'].toString());
    }
    return res;
  }

  Future<Map<String, dynamic>> getAddresses() => get('/account/addresses');

  Future<Map<String, dynamic>> addAddress(Map<String, dynamic> payload) => post('/account/addresses', payload);

  Future<Map<String, dynamic>> updateAddress(int addressId, Map<String, dynamic> payload) =>
      put('/account/addresses', {'id': addressId, ...payload});

  Future<Map<String, dynamic>> deleteAddress(int addressId) =>
      delete('/account/addresses', queryParameters: {'id': addressId});

  Future<Map<String, dynamic>> getWishlist() => get('/wishlist');

  Future<Map<String, dynamic>> toggleWishlist(int productId) =>
      post('/wishlist', {'productId': productId});

  Future<Map<String, dynamic>> removeWishlistItem(int productId) =>
      delete('/wishlist/$productId');

  Future<Map<String, dynamic>> logout() async {
    final res = await post('/auth/logout', {});
    await clearAuth();
    return res;
  }

  Future<Map<String, dynamic>> getOrders() => get('/orders');

  Future<Map<String, dynamic>> getOrderDetails(String orderNumber) => get('/orders/$orderNumber');

  Future<Map<String, dynamic>> trackOrder(String orderId) =>
      get('/orders/track', queryParameters: {'orderId': orderId});

  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderPayload) {
    return post('/orders', orderPayload);
  }

  // --- Payment Gateway & Management Endpoints ---
  Future<Map<String, dynamic>> createPayment({
    required int orderId,
    required String paymentMethod,
    double? amount,
    int? userId,
    Map<String, dynamic>? gatewayDetails,
  }) {
    return post('/payments/create', {
      'orderId': orderId,
      'paymentMethod': paymentMethod,
      if (amount != null) 'amount': amount,
      if (userId != null) 'userId': userId,
      if (gatewayDetails != null) 'gatewayDetails': gatewayDetails,
    });
  }

  Future<Map<String, dynamic>> verifyPayment({
    int? paymentId,
    String? transactionId,
    required String status,
    String? signature,
    Map<String, dynamic>? gatewayResponse,
  }) {
    return post('/payments/verify', {
      if (paymentId != null) 'paymentId': paymentId,
      if (transactionId != null) 'transactionId': transactionId,
      'status': status,
      if (signature != null) 'signature': signature,
      if (gatewayResponse != null) 'gatewayResponse': gatewayResponse,
    });
  }

  Future<Map<String, dynamic>> getPaymentDetails(int paymentId) => get('/payments/$paymentId');

  Future<Map<String, dynamic>> getOrderPayments(int orderId) => get('/payments/order/$orderId');

  Future<Map<String, dynamic>> getUserPayments(int userId) => get('/payments/user/$userId');

  Future<Map<String, dynamic>> refundPayment({
    required int paymentId,
    double? amount,
    String? reason,
  }) {
    return post('/payments/refund', {
      'paymentId': paymentId,
      if (amount != null) 'amount': amount,
      if (reason != null) 'reason': reason,
    });
  }

  // --- Local Order History Cache (for guest and offline tracking, isolated per user) ---
  Future<String?> getCurrentUserId() async {
    try {
      final raw = await _storage.read(key: 'cached_user');
      if (raw != null) {
        final map = jsonDecode(raw);
        if (map['id'] != null) return map['id'].toString();
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> getLocalOrders({String? userId}) async {
    try {
      final uid = userId ?? await getCurrentUserId() ?? 'guest';
      final key = 'local_placed_orders_$uid';
      final raw = await _storage.read(key: key);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveLocalOrder(Map<String, dynamic> order, {String? userId}) async {
    try {
      final uid = userId ?? await getCurrentUserId() ?? 'guest';
      final key = 'local_placed_orders_$uid';
      final current = await getLocalOrders(userId: uid);
      current.removeWhere((o) => o['orderNumber'] == order['orderNumber']);
      current.insert(0, order);
      if (current.length > 20) current.removeRange(20, current.length);
      await _storage.write(key: key, value: jsonEncode(current));
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getStores() => get('/stores');

  Future<Map<String, dynamic>> getStoreSlots({required int storeId, required String date}) =>
      get('/stores/slots', queryParameters: {'storeId': storeId, 'date': date});

  Future<Map<String, dynamic>> getNearestStores({double? lat, double? lng, String? pincode}) {
    final params = <String, dynamic>{};
    if (lat != null && lng != null) {
      params['lat'] = lat;
      params['lng'] = lng;
    }
    if (pincode != null && pincode.isNotEmpty) {
      params['pincode'] = pincode;
    }
    return get('/stores/nearest', queryParameters: params);
  }

  Future<Map<String, dynamic>> checkPincode(String pincode) =>
      get('/delivery/check-pincode', queryParameters: {'pincode': pincode, 'source': 'android_app'});

  Future<Map<String, dynamic>> validateFulfillment(Map<String, dynamic> payload) =>
      post('/checkout/validate-fulfillment', payload);

  Future<Map<String, dynamic>> cancelOrder(String orderNumber, {String? reason}) =>
      post('/orders/$orderNumber/cancel', {
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      });

  Future<Map<String, dynamic>> requestOrderReturn(
    String orderNumber, {
    required String reason,
    String? notes,
  }) =>
      post('/orders/$orderNumber/return', {
        'reason': reason,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });

  Future<Map<String, dynamic>> postReview({
    required int productId,
    required int rating,
    required String comment,
  }) =>
      post('/reviews', {
        'productId': productId,
        'rating': rating,
        'comment': comment,
      });

  Future<Map<String, dynamic>> getNotifications() => get('/notifications');

  Future<Map<String, dynamic>> markNotificationRead({int? notificationId, bool markAll = false}) =>
      patch('/notifications', {
        if (notificationId != null) 'notificationId': notificationId,
        if (markAll) 'markAll': true,
      });

  Future<Map<String, dynamic>> submitContactInquiry({
    required String name,
    String? email,
    required String phone,
    String? subject,
    required String message,
  }) =>
      post('/contact', {
        'name': name,
        if (email != null && email.isNotEmpty) 'email': email,
        'phone': phone,
        if (subject != null && subject.isNotEmpty) 'subject': subject,
        'message': message,
      });

  // --- Taste Quiz Endpoints ---
  Future<Map<String, dynamic>> getQuizQuestions() => get('/quiz/questions');

  Future<Map<String, dynamic>> getCurrentSlogan() => get('/slogans/current');

  Future<Map<String, dynamic>> matchQuiz(Map<String, dynamic> answers) async {
    final sessionId = await getCartSessionId();
    return post('/quiz/match', {
      'answers': answers,
      'sessionId': sessionId,
    });
  }
}
