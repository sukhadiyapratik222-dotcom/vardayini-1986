import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _user != null || (_token != null && _token!.isNotEmpty);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> tryAutoLogin() async {
    _api.onSessionExpired = () {
      _user = null;
      _token = null;
      _api.clearAuth();
      notifyListeners();
    };
    try {
      _token = await _api.getToken();
      if (_token != null && _token!.isNotEmpty) {
        // Hydrate cached user first for instant UI response
        final cached = await _storage.read(key: 'cached_user');
        if (cached != null) {
          try {
            _user = UserModel.fromJson(jsonDecode(cached));
            notifyListeners();
          } catch (_) {}
        }

        // Validate session with backend (and refresh rolling session token if valid)
        final res = await _api.getMe();
        if (res['user'] != null) {
          _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
          await _storage.write(key: 'cached_user', value: jsonEncode(_user!.toJson()));
          final refreshRes = await _api.refreshToken();
          if (refreshRes['success'] == true && refreshRes['token'] != null) {
            _token = refreshRes['token'].toString();
          }
          // Fetch full loyalty stats and orders count in background
          fetchProfile();
        } else if (res['status'] == 401 || res['status'] == 403) {
          await logout();
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.login(email: email.trim(), password: password);
      if (res['success'] == true && res['user'] != null) {
        _token = res['token']?.toString();
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['error']?.toString() ?? 'Invalid credentials. Please verify phone/email and password.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>> sendOtp({
    required String phone,
    String trigger = 'register',
    String? email,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.sendOtp(phone: phone.trim(), trigger: trigger, email: email?.trim());
      _isLoading = false;
      if (res['success'] != true) {
        _error = res['error']?.toString() ?? 'Failed to send OTP.';
      }
      notifyListeners();
      return res;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<bool> verifyOtp({
    required String phone,
    required String otp,
    String trigger = 'login',
    String? otpProof,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.verifyOtp(phone: phone.trim(), otp: otp.trim(), trigger: trigger, otpProof: otpProof);
      if (res['success'] == true && res['user'] != null) {
        _token = res['token']?.toString();
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['error']?.toString() ?? 'OTP verification failed.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? otp,
    String? otpProof,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.register(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
        otp: otp,
        otpProof: otpProof,
      );

      if (res['success'] == true && res['user'] != null) {
        _token = res['token']?.toString();
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['error']?.toString() ?? 'Registration failed. Please check inputs.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchProfile() async {
    if (!isAuthenticated) return;
    try {
      final res = await _api.getProfile();
      if (res['user'] != null) {
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        await _storage.write(key: 'cached_user', value: jsonEncode(_user!.toJson()));
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? email,
    String? avatarUrl,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (name != null) payload['name'] = name.trim();
      if (phone != null) payload['phone'] = phone.trim();
      if (email != null) payload['email'] = email.trim();
      if (avatarUrl != null) payload['avatarUrl'] = avatarUrl.trim();

      final res = await _api.updateProfile(payload);
      if (res['user'] != null || res['success'] == true) {
        if (res['user'] != null) {
          _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        } else {
          _user = _user?.copyWith(
            name: name,
            phone: phone,
            email: email,
            avatarUrl: avatarUrl,
          );
        }
        if (_user != null) {
          await _storage.write(key: 'cached_user', value: jsonEncode(_user!.toJson()));
        }
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('[AuthProvider] updateProfile error: $e');
    }
    return false;
  }

  Future<bool> verifyOtpLogin({
    required String phone,
    required String otp,
    String? otpProof,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.verifyOtp(
        phone: phone.trim(),
        otp: otp.trim(),
        trigger: 'login',
        otpProof: otpProof,
      );
      if (res['success'] == true && res['user'] != null) {
        _token = res['token']?.toString();
        _user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = res['error']?.toString() ?? 'Invalid or expired OTP code.';
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _user = null;
    _token = null;
    try {
      await _api.logout();
    } catch (_) {}
    notifyListeners();
  }
}
