import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpPhoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _obscurePassword = true;
  bool _isOtpMode = false;
  bool _otpSent = false;
  bool _sendingOtp = false;
  String? _otpInfo;

  @override
  void dispose() {
    _loginIdController.dispose();
    _passwordController.dispose();
    _otpPhoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _onAuthSuccess() async {
    if (!mounted) return;
    await context.read<CartProvider>().fetchCart();
    if (!mounted) return;
    context.read<WishlistProvider>().fetchWishlist();
    context.read<NotificationProvider>().fetchNotifications();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Welcome back to Vardayini Sweets!'),
        backgroundColor: AppTheme.success,
      ),
    );
    Navigator.pop(context, true);
  }

  Future<void> _sendOtp() async {
    final phone = _otpPhoneController.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid 10-digit Indian mobile number.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() {
      _sendingOtp = true;
      _otpInfo = null;
    });
    final res = await ApiService().sendOtp(phone: phone, trigger: 'login');
    if (!mounted) return;
    setState(() => _sendingOtp = false);

    if (res['success'] == true) {
      setState(() {
        _otpSent = true;
        _otpInfo = res['devOtp'] != null
            ? 'Verification code sent (Dev OTP: ${res['devOtp']})'
            : '6-digit verification code sent via SMS.';
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['error']?.toString() ?? 'Failed to send OTP'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Customer Login')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const Icon(Icons.verified_user_outlined, size: 56, color: AppTheme.royalBlue),
              const SizedBox(height: 14),
              Text(
                'Welcome Back to Vardayini',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in to manage orders, addresses, loyalty points and wishlist',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 20),

              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Password'), icon: Icon(Icons.lock_outline)),
                  ButtonSegment(value: true, label: Text('Mobile OTP'), icon: Icon(Icons.sms_outlined)),
                ],
                selected: {_isOtpMode},
                onSelectionChanged: (s) => setState(() => _isOtpMode = s.first),
              ),
              const SizedBox(height: 24),

              if (!_isOtpMode) ...[
                TextFormField(
                  controller: _loginIdController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email or Mobile Number',
                    hintText: 'you@example.com or 10-digit phone',
                    prefixIcon: Icon(Icons.person_outline, color: AppTheme.royalBlue),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter email or mobile number' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.royalBlue),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'Enter your password' : null,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Login Securely',
                  isLoading: authProv.isLoading,
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final ok = await authProv.login(
                      email: _loginIdController.text.trim(),
                      password: _passwordController.text,
                    );
                    if (!mounted) return;
                    if (ok) {
                      await _onAuthSuccess();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(authProv.error ?? 'Login failed'),
                          backgroundColor: AppTheme.error,
                        ),
                      );
                    }
                  },
                ),
              ] else ...[
                TextFormField(
                  controller: _otpPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: '10-Digit Mobile Number',
                    hintText: 'e.g. 9876543210',
                    prefixIcon: Icon(Icons.phone_android, color: AppTheme.royalBlue),
                  ),
                ),
                const SizedBox(height: 12),
                if (_otpSent) ...[
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: '6-Digit Verification OTP',
                      prefixIcon: Icon(Icons.pin_outlined, color: AppTheme.royalBlue),
                    ),
                  ),
                  if (_otpInfo != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _otpInfo!,
                        style: const TextStyle(fontSize: 12, color: AppTheme.success, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                CustomButton(
                  label: _otpSent ? 'Verify & Sign In' : 'Send Login OTP',
                  isLoading: _sendingOtp || authProv.isLoading,
                  onPressed: () async {
                    if (!_otpSent) {
                      await _sendOtp();
                      return;
                    }
                    final phone = _otpPhoneController.text.replaceAll(RegExp(r'\D'), '');
                    final ok = await authProv.verifyOtpLogin(
                      phone: phone,
                      otp: _otpController.text.trim(),
                    );
                    if (!mounted) return;
                    if (ok) {
                      await _onAuthSuccess();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(authProv.error ?? 'OTP verification failed'),
                          backgroundColor: AppTheme.error,
                        ),
                      );
                    }
                  },
                ),
                if (_otpSent)
                  TextButton(
                    onPressed: _sendingOtp ? null : _sendOtp,
                    child: const Text('Resend OTP'),
                  ),
              ],

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('New to Vardayini? ', style: TextStyle(color: AppTheme.textMuted)),
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
                      );
                      if (result == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    child: const Text('Create Account', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
