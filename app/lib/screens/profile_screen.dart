import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/sweet_image.dart';
import 'about_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'order_tracking_screen.dart';
import 'shop_screen.dart';
import 'stores_screen.dart';
import 'support_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _api = ApiService();

  List<Map<String, dynamic>> _addresses = [];
  int _wishlistCount = 0;
  bool _isLoadingData = false;
  bool _orderNotifications = true;
  bool _festiveOffers = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCustomerData();
    });
  }

  Future<void> _loadCustomerData() async {
    final authProv = context.read<AuthProvider>();
    if (!authProv.isAuthenticated) return;

    if (mounted) setState(() => _isLoadingData = true);

    try {
      await authProv.fetchProfile();
      final addrRes = await _api.getAddresses();
      final wishRes = await _api.getWishlist();

      if (mounted) {
        setState(() {
          final rawAddr = addrRes['addresses'] ?? addrRes['data'];
          if (rawAddr is List) {
            _addresses = rawAddr.cast<Map<String, dynamic>>();
          }
          final rawWish = wishRes['items'] ?? wishRes['data'] ?? wishRes['wishlist'];
          if (rawWish is List) {
            _wishlistCount = rawWish.length;
          }
        });
      }
    } catch (e) {
      debugPrint('[ProfileScreen] loadCustomerData notice: $e');
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  void _showEditProfileDialog() {
    final authProv = context.read<AuthProvider>();
    final user = authProv.user;
    if (user == null) return;

    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final emailCtrl = TextEditingController(text: user.email ?? '');
    final avatarCtrl = TextEditingController(text: user.avatarUrl ?? '');
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Profile',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.royalBlue,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: AppTheme.borderLight),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: const Icon(Icons.person_outline, color: AppTheme.royalBlue),
                  filled: true,
                  fillColor: AppTheme.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: const Icon(Icons.phone_outlined, color: AppTheme.royalBlue),
                  filled: true,
                  fillColor: AppTheme.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: const Icon(Icons.mail_outline, color: AppTheme.royalBlue),
                  filled: true,
                  fillColor: AppTheme.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avatarCtrl,
                decoration: InputDecoration(
                  labelText: 'Profile Picture URL (optional)',
                  prefixIcon: const Icon(Icons.image_outlined, color: AppTheme.royalBlue),
                  hintText: 'https://...',
                  filled: true,
                  fillColor: AppTheme.canvas,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          setModalState(() => isSaving = true);
                          final ok = await authProv.updateProfile(
                            name: nameCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            avatarUrl: avatarCtrl.text.trim(),
                          );
                          setModalState(() => isSaving = false);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Profile updated successfully!'
                                    : 'Profile update failed. Please try again.'),
                                backgroundColor: ok ? AppTheme.success : AppTheme.error,
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Save Profile Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSavedAddressesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Saved Addresses',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.royalBlue,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: AppTheme.borderLight),
              if (_addresses.isEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.location_off_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 10),
                        const Text(
                          'No saved addresses yet',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Add your home or office address for fast Kalol delivery',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _addresses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final addr = _addresses[idx];
                      final label = addr['label'] ?? 'Home';
                      final line1 = addr['line1'] ?? addr['address'] ?? '';
                      final city = addr['city'] ?? 'Kalol';
                      final pincode = addr['pincode'] ?? '382721';
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.royalBlueSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.location_on, color: AppTheme.royalBlue, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$line1, $city - $pincode',
                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppTheme.error, size: 20),
                              onPressed: () async {
                                final id = addr['id'];
                                final parsedId = int.tryParse(id?.toString() ?? '');
                                if (parsedId != null) {
                                  await _api.deleteAddress(parsedId);
                                  setModalState(() {
                                    _addresses.removeAt(idx);
                                  });
                                  if (mounted) setState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.royalBlue,
                    side: const BorderSide(color: AppTheme.royalBlue),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add New Address', style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showAddAddressDialog();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddAddressDialog() {
    final authProv = context.read<AuthProvider>();
    final user = authProv.user;
    final lineCtrl = TextEditingController(text: user?.address ?? '');
    final cityCtrl = TextEditingController(text: user?.city ?? 'Kalol');
    final pinCtrl = TextEditingController(text: user?.pincode ?? '382721');
    final labelCtrl = TextEditingController(text: 'Home');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Delivery Address', style: TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Label (e.g. Home, Office)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: lineCtrl,
                decoration: const InputDecoration(labelText: 'House / Street / Area'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'City'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pincode'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.royalBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (lineCtrl.text.trim().isEmpty) return;
              final addrRes = await _api.addAddress({
                'label': labelCtrl.text.trim(),
                'fullName': user?.name ?? 'Customer',
                'phone': user?.phone ?? '',
                'line1': lineCtrl.text.trim(),
                'city': cityCtrl.text.trim(),
                'pincode': pinCtrl.text.trim(),
                'state': 'Gujarat',
              });
              if (!mounted) return;
              if (addrRes['error'] != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(addrRes['error'].toString()),
                    backgroundColor: AppTheme.error,
                  ),
                );
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx);
              _loadCustomerData();
            },
            child: const Text('Save Address'),
          ),
        ],
      ),
    );
  }

  void _showTrackOrderDialog() {
    final trackCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.local_shipping_outlined, color: AppTheme.royalBlue),
            SizedBox(width: 8),
            Text('Track Your Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your order number to view real-time kitchen bhati preparation & dispatch status:',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: trackCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: 'e.g. VSM-20261127-1234',
                prefixIcon: const Icon(Icons.receipt_outlined, color: AppTheme.royalBlue),
                filled: true,
                fillColor: AppTheme.canvas,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.royalBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final query = trackCtrl.text.trim();
              if (query.isEmpty) return;
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderTrackingScreen(orderNumber: query),
                ),
              );
            },
            child: const Text('Track Now'),
          ),
        ],
      ),
    );
  }

  void _showPaymentPreferencesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.payment, color: AppTheme.royalBlue),
            SizedBox(width: 8),
            Text('Payment Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPaymentMethodTile(
              icon: Icons.qr_code_2,
              title: 'UPI Instant Pay',
              subtitle: 'GPay, PhonePe, Paytm (vardayinisweet@okaxis)',
              isDefault: true,
            ),
            const SizedBox(height: 10),
            _buildPaymentMethodTile(
              icon: Icons.money,
              title: 'Cash On Delivery (COD)',
              subtitle: 'Pay at counter or on doorstep in Kalol',
              isDefault: false,
            ),
            const SizedBox(height: 10),
            _buildPaymentMethodTile(
              icon: Icons.credit_card,
              title: 'Cards & NetBanking',
              subtitle: 'Visa, MasterCard, RuPay (100% Encrypted)',
              isDefault: false,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDefault,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDefault ? AppTheme.royalBlue : AppTheme.borderLight),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.royalBlue, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    if (isDefault) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.saffronGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'DEFAULT',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.royalBlue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'Are you sure you want to sign out from your Vardayini Sweets account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<CartProvider>().clearCart();
              context.read<WishlistProvider>().clearLocal();
              context.read<NotificationProvider>().clearLocal();
              context.read<AuthProvider>().logout();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();
    final user = authProv.user;
    final isAuth = authProv.isAuthenticated && user != null;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        bottom: _isLoadingData
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(color: AppTheme.saffronGold, backgroundColor: Colors.transparent),
              )
            : null,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Account',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
            ),
            Text(
              'Vardayini Royal Heritage Club',
              style: TextStyle(fontSize: 11, color: AppTheme.saffronGold, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          if (isAuth)
            IconButton(
              icon: const Icon(Icons.edit_note, color: AppTheme.royalBlue, size: 26),
              tooltip: 'Edit Profile',
              onPressed: _showEditProfileDialog,
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.royalBlue, size: 22),
            tooltip: 'Refresh',
            onPressed: _loadCustomerData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomerData,
        color: AppTheme.royalBlue,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 1. Profile Header
            if (isAuth) _buildAuthenticatedHeader(user) else _buildGuestHeader(),

            const SizedBox(height: 16),

            // 2. Royal Membership & Loyalty Card (Only for authenticated patrons)
            if (isAuth) ...[
              _buildMembershipCard(user),
              const SizedBox(height: 16),
            ],

            // 3. Quick Stats Grid
            if (isAuth) ...[
              _buildQuickStatsGrid(user),
              const SizedBox(height: 20),
            ],

            // 4. Section: Orders & Tracking
            _buildSectionHeader('ORDERS & DELIVERIES'),
            const SizedBox(height: 8),
            _buildCardGroup([
              _buildMenuTile(
                icon: Icons.receipt_long_outlined,
                title: 'My Orders & Invoices',
                subtitle: isAuth
                    ? '${user.totalOrders} total orders placed'
                    : 'View your previous purchases',
                badge: isAuth && user.activeOrders > 0 ? '${user.activeOrders} Active' : null,
                badgeColor: AppTheme.saffronGold,
                onTap: () {
                  if (isAuth) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen()));
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  }
                },
              ),
              _buildMenuTile(
                icon: Icons.local_shipping_outlined,
                title: 'Track Active Order',
                subtitle: 'Live kitchen & bhati preparation status',
                onTap: _showTrackOrderDialog,
              ),
            ]),

            const SizedBox(height: 20),

            // 5. Section: Account & Preferences
            _buildSectionHeader('ACCOUNT PREFERENCES'),
            const SizedBox(height: 8),
            _buildCardGroup([
              _buildMenuTile(
                icon: Icons.location_on_outlined,
                title: 'Saved Delivery Addresses',
                subtitle: isAuth
                    ? '${_addresses.length} registered locations in Kalol'
                    : 'Manage home & office drop points',
                onTap: () {
                  if (isAuth) {
                    _showSavedAddressesSheet();
                  } else {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  }
                },
              ),
              _buildMenuTile(
                icon: Icons.favorite_border,
                title: 'Wishlist & Favorite Mithai',
                subtitle: isAuth
                    ? '${context.watch<WishlistProvider>().count > 0 ? context.watch<WishlistProvider>().count : _wishlistCount} saved items'
                    : 'Save sweets to order later',
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen()));
                },
              ),
              _buildMenuTile(
                icon: Icons.notifications_none_outlined,
                title: 'Notifications & Offers',
                subtitle: 'Order alerts, pickup OTPs & festive promos',
                badge: context.watch<NotificationProvider>().unreadCount > 0
                    ? '${context.watch<NotificationProvider>().unreadCount} New'
                    : null,
                badgeColor: AppTheme.saffronGold,
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                },
              ),
              _buildMenuTile(
                icon: Icons.payment_outlined,
                title: 'Payment Preferences',
                subtitle: 'UPI, Cash on Delivery & Saved Cards',
                onTap: _showPaymentPreferencesDialog,
              ),
              _buildSwitchTile(
                icon: Icons.notifications_active_outlined,
                title: 'WhatsApp Order Updates',
                subtitle: 'Instant dispatch & delivery notifications',
                value: _orderNotifications,
                onChanged: (val) {
                  setState(() => _orderNotifications = val);
                },
              ),
              _buildSwitchTile(
                icon: Icons.celebration_outlined,
                title: 'Festive Offers & Secret Drops',
                subtitle: 'Diwali, Rakhi & seasonal hamper alerts',
                value: _festiveOffers,
                onChanged: (val) {
                  setState(() => _festiveOffers = val);
                },
              ),
            ]),

            const SizedBox(height: 20),

            // 6. Section: Help & Kalol Heritage
            _buildSectionHeader('HELP & HERITAGE'),
            const SizedBox(height: 8),
            _buildCardGroup([
              _buildMenuTile(
                icon: Icons.support_agent_outlined,
                title: 'Customer Support & Helpdesk',
                subtitle: 'Send inquiry, Helpline & 24h Exchange Policy',
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
                },
              ),
              _buildMenuTile(
                icon: Icons.storefront_outlined,
                title: 'Flagship Outlets & Counters',
                subtitle: 'Kalol Main Bazaar & Satellite Desks',
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const StoresScreen()));
                },
              ),
              _buildMenuTile(
                icon: Icons.history_edu_outlined,
                title: 'Our 75-Year Kalol Heritage',
                subtitle: 'Authentic pure cow ghee traditions since 1951',
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
                },
              ),
            ]),

            const SizedBox(height: 24),

            // 7. Sign Out / Login CTA
            if (isAuth)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppTheme.borderLight),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.logout, color: AppTheme.error, size: 20),
                    ),
                    title: const Text(
                      'Sign Out',
                      style: TextStyle(
                        color: AppTheme.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Safely exit your patron session',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 18),
                    onTap: _confirmSignOut,
                  ),
                ),
              ),

            // Footer
            Center(
              child: Column(
                children: [
                  const BrandLogo(size: 32, isLight: false, showText: false),
                  const SizedBox(height: 8),
                  const Text(
                    'VARDAYINI SWEET MART • KALOL',
                    style: TextStyle(
                      color: AppTheme.royalBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Authentic Mithai App v1.0.0+1 • Est. 1951',
                    style: TextStyle(color: AppTheme.textMuted.withValues(alpha: 0.8), fontSize: 10),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Sub-Widgets ---

  Widget _buildAuthenticatedHeader(UserModel user) {
    final avatar = user.avatarUrl;
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : 'V';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF071C54), AppTheme.royalBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.royalBlue.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar with gold border & edit badge
              Stack(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.saffronGold, width: 2),
                    ),
                    child: ClipOval(
                      child: (avatar != null && avatar.isNotEmpty)
                          ? SweetImage(imageUrl: avatar, fit: BoxFit.cover)
                          : Container(
                              color: AppTheme.saffronGold,
                              child: Center(
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.royalBlue,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _showEditProfileDialog,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.saffronGold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.edit, size: 12, color: AppTheme.royalBlue),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              // Name, contact, customer badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.phone ?? user.email ?? 'Valued Patron',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.saffronGold,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            user.tierBadge.isNotEmpty ? user.tierBadge : '👑 Royal Patron',
                            style: const TextStyle(
                              color: AppTheme.royalBlue,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (user.customerId != null)
                          Text(
                            user.customerId!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 10,
                              fontFamily: 'monospace',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Quick Profile Edit Action Banner
          InkWell(
            onTap: _showEditProfileDialog,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.tune, color: AppTheme.saffronGold, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'Edit Personal Details & Profile Picture',
                    style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestHeader() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF071C54), AppTheme.royalBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.royalBlue.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const BrandLogo(size: 64, isLight: true, showText: false),
          const SizedBox(height: 12),
          const Text(
            'Welcome to Vardayini Sweets',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Sign in to access Mithai Rewards, track orders & save delivery addresses',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.saffronGold,
              foregroundColor: AppTheme.royalBlue,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.login, size: 18),
            label: const Text('Sign In / Register', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipCard(UserModel user) {
    final points = user.loyaltyPoints;
    final rupeeValue = (points * 0.1).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.saffronGold.withValues(alpha: 0.4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.saffronGold.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.goldSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.stars, color: AppTheme.goldDark, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Royal Rewards Balance',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '$points Mithai Points',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.royalBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.royalBlueSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '₹$rupeeValue Value',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.royalBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.borderLight),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPerkItem(Icons.local_shipping, 'Free Delivery'),
              _buildPerkItem(Icons.card_giftcard, 'Festive Perks'),
              _buildPerkItem(Icons.fastfood, 'Early Bhati'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerkItem(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppTheme.goldDark),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textMain, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildQuickStatsGrid(UserModel user) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'Orders',
            value: '${user.totalOrders}',
            icon: Icons.shopping_bag_outlined,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen()));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            title: 'Active',
            value: '${user.activeOrders}',
            icon: Icons.pending_actions_outlined,
            highlight: user.activeOrders > 0,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen()));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            title: 'Wishlist',
            value: '$_wishlistCount',
            icon: Icons.favorite_border,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen()));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildStatCard(
            title: 'Addresses',
            value: '${_addresses.length}',
            icon: Icons.location_on_outlined,
            onTap: _showSavedAddressesSheet,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    bool highlight = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: highlight ? AppTheme.saffronGold : AppTheme.borderLight,
          width: highlight ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: highlight ? AppTheme.goldDark : AppTheme.royalBlue,
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: highlight ? AppTheme.goldDark : AppTheme.royalBlue,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: AppTheme.textMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildCardGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.royalBlueSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppTheme.royalBlue, size: 20),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                color: AppTheme.textMain,
              ),
            ),
          ),
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor ?? AppTheme.saffronGold,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: AppTheme.royalBlue,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 18),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.royalBlueSoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppTheme.royalBlue, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.5,
          color: AppTheme.textMain,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
      ),
      activeThumbColor: AppTheme.royalBlue,
      value: value,
      onChanged: onChanged,
    );
  }
}
