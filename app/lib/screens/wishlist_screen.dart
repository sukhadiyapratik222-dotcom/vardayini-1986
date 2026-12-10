import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/wishlist_provider.dart';
import '../utils/theme.dart';
import '../widgets/sweet_image.dart';
import 'login_screen.dart';
import 'product_detail_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<WishlistProvider>().fetchWishlist();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();
    final wishlistProv = context.watch<WishlistProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('My Saved Sweets')),
      body: !authProv.isAuthenticated
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.favorite_border, size: 64, color: AppTheme.textMuted),
                    const SizedBox(height: 12),
                    const Text(
                      'Sign in to sync your Wishlist',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Your favourites automatically stay synced between mobile and the website.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                        if (context.mounted) {
                          context.read<WishlistProvider>().fetchWishlist();
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.royalBlue, foregroundColor: Colors.white),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () => wishlistProv.fetchWishlist(),
              color: AppTheme.royalBlue,
              child: wishlistProv.isLoading && wishlistProv.items.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.royalBlue))
                  : wishlistProv.items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Icon(Icons.favorite_border, size: 64, color: AppTheme.textMuted),
                            SizedBox(height: 12),
                            Center(
                              child: Text(
                                'Your Wishlist is Empty',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.royalBlue),
                              ),
                            ),
                            SizedBox(height: 6),
                            Center(
                              child: Text(
                                'Tap the heart on any sweet box to save it here.',
                                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: wishlistProv.items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = wishlistProv.items[index];
                            final productJson = (item['product'] is Map)
                                ? Map<String, dynamic>.from(item['product'] as Map)
                                : item;
                            final productId = (item['productId'] as num?)?.toInt() ??
                                (item['product_id'] as num?)?.toInt() ??
                                (productJson['id'] as num?)?.toInt() ??
                                0;
                            final name = productJson['name']?.toString() ?? item['name']?.toString() ?? 'Sweet Box';
                            final slug = productJson['slug']?.toString() ?? item['slug']?.toString() ?? '';
                            final imageUrl = productJson['imageUrl']?.toString() ??
                                productJson['image_url']?.toString() ??
                                item['imageUrl']?.toString() ??
                                '';
                            final price = (productJson['fromPrice'] as num?)?.toDouble() ??
                                (productJson['price'] as num?)?.toDouble() ??
                                (item['fromPrice'] as num?)?.toDouble() ??
                                0.0;

                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                final model = ProductModel.fromJson({
                                  ...productJson,
                                  'id': productId,
                                  'name': name,
                                  'slug': slug,
                                  'imageUrl': imageUrl,
                                  'fromPrice': price,
                                });
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => ProductDetailScreen(product: model)),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.borderLight),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: SizedBox(
                                        width: 70,
                                        height: 70,
                                        child: SweetImage(imageUrl: imageUrl, fit: BoxFit.cover),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (price > 0) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              '₹${price.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                color: AppTheme.royalBlue,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppTheme.error),
                                      onPressed: () => wishlistProv.removeProduct(productId),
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
