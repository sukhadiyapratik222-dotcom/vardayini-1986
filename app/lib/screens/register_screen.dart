import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();
  final _otpController = TextEditingController();

  bool _obscurePassword = true;
  bool _sendingOtp = false;
  bool _otpRequested = false;
  String? _otpNotice;

  static final RegExp _strongPasswordRegex = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&#^()_\-+=]).{8,64}$',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendRegisterOtp() async {
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid 10-digit Indian mobile number first.'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _sendingOtp = true);
    final res = await ApiService().sendOtp(
      phone: phone,
      trigger: 'register',
      email: _emailController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sendingOtp = false);

    if (res['success'] == true) {
      setState(() {
        _otpRequested = true;
        _otpNotice = res['devOtp'] != null
            ? 'OTP sent (Dev OTP: ${res['devOtp']})'
            : '6-digit verification code sent via SMS.';
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['error']?.toString() ?? 'Could not send OTP'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;
    final authProv = context.read<AuthProvider>();
    final phone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final email = _emailController.text.trim();

    final ok = await authProv.register(
      name: _nameController.text.trim(),
      phone: phone,
      email: email,
      password: _passwordController.text,
      otp: _otpController.text.trim(),
    );
    if (!mounted) return;

    if (ok) {
      final optionalAddr = _addressController.text.trim();
      if (optionalAddr.length >= 5) {
        try {
          await ApiService().addAddress({
            'label': 'Home',
            'fullName': _nameController.text.trim(),
            'phone': phone,
            'line1': optionalAddr,
            'city': 'Kalol',
            'state': 'Gujarat',
            'pincode': '382721',
            'isDefault': true,
          });
        } catch (_) {}
      }

      if (!mounted) return;
      await context.read<CartProvider>().fetchCart();
      if (!mounted) return;
      context.read<WishlistProvider>().fetchWishlist();
      context.read<NotificationProvider>().fetchNotifications();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account registered! Welcome to Vardayini Sweets.'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context, true);
      return;
    }

    final err = authProv.error ?? 'Registration failed';
    if (err.toLowerCase().contains('otp') && !_otpRequested) {
      await _sendRegisterOtp();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err), backgroundColor: AppTheme.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Join Vardayini Family',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              const Text(
                'Order pure ghee sweets with one account across app & website',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  prefixIcon: Icon(Icons.person_outline, color: AppTheme.royalBlue),
                ),
                validator: (val) => val == null || val.trim().length < 2 ? 'Enter your full name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number (10 digits) *',
                  prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.royalBlue),
                ),
                validator: (val) {
                  final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                    return 'Enter a valid 10-digit Indian mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address *',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.email_outlined, color: AppTheme.royalBlue),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty || !val.contains('@')) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password *',
                  helperText: '8+ chars with uppercase, lowercase, number & symbol (@\$!%*?&)',
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.royalBlue),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (val) {
                  if (val == null || !_strongPasswordRegex.hasMatch(val)) {
                    return 'Use 8+ chars with A-Z, a-z, 0-9 & a special symbol';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Delivery Address (Optional)',
                  prefixIcon: Icon(Icons.location_on_outlined, color: AppTheme.royalBlue),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Mobile OTP (if required)',
                        prefixIcon: Icon(Icons.verified_outlined, color: AppTheme.royalBlue),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _sendingOtp ? null : _sendRegisterOtp,
                    child: Text(_sendingOtp ? 'Sending...' : (_otpRequested ? 'Resend' : 'Get OTP')),
                  ),
                ],
              ),
              if (_otpNotice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _otpNotice!,
                    style: const TextStyle(fontSize: 12, color: AppTheme.success, fontWeight: FontWeight.w600),
                  ),
                ),

              const SizedBox(height: 24),
              CustomButton(
                label: 'Register & Continue',
                isLoading: authProv.isLoading,
                onPressed: _submitRegistration,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
