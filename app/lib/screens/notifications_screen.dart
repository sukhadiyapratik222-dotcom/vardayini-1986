import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/theme.dart';
import 'order_tracking_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationProvider>().fetchNotifications();
      }
    });
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'pickup_ready':
        return Icons.storefront;
      case 'promo':
      case 'offer':
        return Icons.local_offer_outlined;
      case 'order_update':
        return Icons.local_shipping_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifProv = context.watch<NotificationProvider>();
    final isAuth = context.watch<AuthProvider>().isAuthenticated;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: const Text('Notifications & Offers'),
        actions: [
          if (isAuth && notifProv.unreadCount > 0)
            TextButton(
              onPressed: () => notifProv.markAllAsRead(),
              child: const Text(
                'Mark all read',
                style: TextStyle(color: AppTheme.royalBlue, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => notifProv.fetchNotifications(),
        color: AppTheme.royalBlue,
        child: notifProv.isLoading && notifProv.items.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppTheme.royalBlue))
            : notifProv.error != null && notifProv.items.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      Center(
                        child: Column(
                          children: [
                            const Icon(Icons.wifi_off, size: 48, color: AppTheme.textMuted),
                            const SizedBox(height: 12),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(notifProv.error!, textAlign: TextAlign.center),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => notifProv.fetchNotifications(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : notifProv.items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Icon(Icons.notifications_none, size: 64, color: AppTheme.textMuted),
                          SizedBox(height: 12),
                          Center(
                            child: Text(
                              'No notifications yet',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.royalBlue),
                            ),
                          ),
                          SizedBox(height: 6),
                          Center(
                            child: Text(
                              'Order updates and festive offers will appear here.',
                              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: notifProv.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = notifProv.items[index];
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              if (!item.isRead && isAuth) {
                                await notifProv.markAsRead(item.id);
                              }
                              if (item.orderNumber != null &&
                                  item.orderNumber!.isNotEmpty &&
                                  context.mounted) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => OrderTrackingScreen(orderNumber: item.orderNumber!),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: item.isRead ? Colors.white : AppTheme.royalBlueSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: item.isRead
                                      ? AppTheme.borderLight
                                      : AppTheme.royalBlue.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: item.isBroadcast
                                          ? AppTheme.saffronGold.withValues(alpha: 0.2)
                                          : AppTheme.royalBlue.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _iconForType(item.type),
                                      color: AppTheme.royalBlue,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                                                  color: AppTheme.textMain,
                                                ),
                                              ),
                                            ),
                                            if (!item.isRead && isAuth)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: AppTheme.saffronGold,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.message,
                                          style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted, height: 1.35),
                                        ),
                                        if (item.orderNumber != null && item.orderNumber!.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            'Tap to track #${item.orderNumber} →',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.royalBlue,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
