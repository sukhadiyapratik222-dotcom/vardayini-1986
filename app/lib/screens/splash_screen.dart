import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/config_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/product_provider.dart';
import '../providers/wishlist_provider.dart';
import '../utils/theme.dart';
import '../widgets/brand_logo.dart';
import 'main_shell_screen.dart';
import 'maintenance_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    final configProv = context.read<ConfigProvider>();
    final authProv = context.read<AuthProvider>();
    final prodProv = context.read<ProductProvider>();
    final cartProv = context.read<CartProvider>();
    final notifProv = context.read<NotificationProvider>();
    final wishlistProv = context.read<WishlistProvider>();

    await Future.wait([
      configProv.fetchConfig(),
      authProv.tryAutoLogin(),
      prodProv.fetchHomeProducts(),
      prodProv.fetchProducts(),
    ]);

    if (!mounted) return;
    cartProv.fetchCart();
    notifProv.fetchNotifications();
    if (authProv.isAuthenticated) {
      wishlistProv.fetchWishlist();
    }

    if (configProv.isMaintenance) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MaintenanceScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShellScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.royalBlue,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BrandLogo(
              size: 96,
              isLight: true,
              showText: false,
            ),
            SizedBox(height: 24),
            Text(
              'VARDAYINI',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'SWEET MART · ESTD 1951',
              style: TextStyle(
                color: Color(0xFFDFB755),
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
            SizedBox(height: 12),
            Text(
              '100% Shuddh Desi Ghee · Kalol Karigar Heritage',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 48),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.saffronGold),
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}
