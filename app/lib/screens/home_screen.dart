import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/config_model.dart';
import '../providers/cart_provider.dart';
import '../providers/config_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/product_provider.dart';
import '../utils/theme.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/brand_logo.dart';
import '../widgets/category_pill.dart';
import '../widgets/product_card.dart';
import '../widgets/section_header.dart';
import '../widgets/sweet_image.dart';
import '../services/api_service.dart';
import 'about_screen.dart';
import 'product_detail_screen.dart';
import 'stores_screen.dart';
import 'shop_screen.dart';
import 'taste_quiz_screen.dart';
import 'cart_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final configProv = context.watch<ConfigProvider>();
    final prodProv = context.watch<ProductProvider>();
    final cartProv = context.read<CartProvider>();
    final cartCount = context.watch<CartProvider>().itemCount;
    final mobile = configProv.mobileManagement;
    final primaryColor = configProv.primaryColor;
    final accentColor = configProv.accentColor;
    final bgColor = configProv.backgroundColor;
    final notifCount = context.watch<NotificationProvider>().unreadCount;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const BrandLogo(
          size: 34,
          showText: true,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: primaryColor, size: 22),
            tooltip: 'Search',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ShopScreen()),
              );
            },
          ),
          IconButton(
            icon: Badge(
              isLabelVisible: notifCount > 0,
              label: Text('$notifCount'),
              backgroundColor: accentColor,
              textColor: primaryColor,
              child: Icon(Icons.notifications_none_outlined,
                  color: primaryColor, size: 22),
            ),
            tooltip: 'Notifications & Offers',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          IconButton(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              backgroundColor: accentColor,
              textColor: primaryColor,
              child: Icon(Icons.shopping_bag_outlined,
                  color: primaryColor, size: 22),
            ),
            tooltip: 'Cart',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
          IconButton(
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person,
                size: 18,
                color: Colors.white,
              ),
            ),
            tooltip: 'My Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            configProv.fetchConfig(),
            prodProv.fetchHomeProducts(),
            context.read<NotificationProvider>().fetchNotifications(),
          ]);
        },
        color: primaryColor,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // 1. Dynamic Top Announcement Bar (Managed by Admin Mobile View)
            if (mobile.announcement.enabled &&
                mobile.announcement.text.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColor,
                      primaryColor.withValues(alpha: 0.88),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.local_shipping_outlined,
                        color: accentColor, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        mobile.announcement.text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (mobile.announcement.couponCode.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: accentColor.withValues(alpha: 0.6)),
                        ),
                        child: Text(
                          mobile.announcement.couponCode,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 12),

            // 2. Artisanal Mobile Hero Card (Managed by Admin Mobile View)
            if (mobile.hero.enabled && mobile.hero.title.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _ArtisanalHeroCard(
                  hero: mobile.hero,
                  primaryColor: primaryColor,
                  accentColor: accentColor,
                  onTap: () {
                    if (mobile.hero.buttonLink.isNotEmpty) {
                      final cleanSlug =
                          mobile.hero.buttonLink.split('/').last.trim();
                      final match = prodProv.products
                          .where((p) => p.slug == cleanSlug && p.isActive)
                          .firstOrNull;
                      if (match != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailScreen(product: match)),
                        );
                        return;
                      }
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ShopScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 3. Hero Carousel (If configured with multiple active banners)
            if (configProv.banners.isNotEmpty &&
                (!mobile.hero.enabled || configProv.banners.length > 1)) ...[
              BannerCarousel(
                banners: configProv.banners,
                onBannerTap: (banner) {
                  if (banner.actionType == 'product' &&
                      banner.actionValue != null) {
                    final match = prodProv.products
                        .where(
                            (p) => p.slug == banner.actionValue && p.isActive)
                        .firstOrNull;
                    if (match != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailScreen(product: match)),
                      );
                    }
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ShopScreen()),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
            ],

            // 4. Delicacies Marquee Ticker (Managed by Admin Mobile View)
            if (mobile.marquee.enabled && mobile.marquee.items.isNotEmpty) ...[
              _MarqueeTicker(
                items: mobile.marquee.items,
                accentColor: accentColor,
                primaryColor: primaryColor,
                onTapItem: (item) {
                  prodProv.setCategory('all');
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ShopScreen()),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],

            // 5. Shop By Category (Managed by Admin Mobile View)
            if (mobile.categories.enabled) ...[
              SectionHeader(
                title: mobile.categories.title.isNotEmpty
                    ? mobile.categories.title
                    : 'Shop By Category',
                subtitle: 'Freshly prepared delicacies daily',
                actionText: mobile.categories.viewAllText.isNotEmpty
                    ? mobile.categories.viewAllText
                    : 'View All',
                onAction: () {
                  prodProv.setCategory('all');
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ShopScreen()),
                  );
                },
              ),
              // Circular Category Avatars (exact match of Admin Studio Mockup)
              if (mobile.categories.items.isNotEmpty) ...[
                SizedBox(
                  height: 94,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: mobile.categories.items.length,
                    itemBuilder: (context, index) {
                      final cat = mobile.categories.items[index];
                      return GestureDetector(
                        onTap: () {
                          prodProv.setCategory(cat.slug);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const ShopScreen()),
                          );
                        },
                        child: Container(
                          width: 72,
                          margin: const EdgeInsets.only(right: 12),
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: accentColor.withValues(alpha: 0.6),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: SweetImage(
                                    imageUrl: cat.imageUrl,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                cat.name,
                                style: TextStyle(
                                  color: primaryColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Standard category filter pills
              if (configProv.categories.isNotEmpty)
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: configProv.categories.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return CategoryPill(
                          label: 'All Items',
                          isSelected: prodProv.selectedCategory == 'all',
                          onTap: () => prodProv.setCategory('all'),
                        );
                      }
                      final cat = configProv.categories[index - 1];
                      return CategoryPill(
                        label: cat.name,
                        isSelected: prodProv.selectedCategory == cat.slug,
                        onTap: () => prodProv.setCategory(cat.slug),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
            ],

            // Weekly Slogan Card (matching website /api/slogans/current)
            FutureBuilder<Map<String, dynamic>>(
              future: ApiService().getCurrentSlogan(),
              builder: (context, snapshot) {
                final slogan = (snapshot.data?['data'] ?? snapshot.data?['slogan']) as Map<String, dynamic>?;
                if (slogan == null) return const SizedBox.shrink();
                if (slogan['settings'] is Map && slogan['settings']['enabled'] == false) {
                  return const SizedBox.shrink();
                }
                final title = (slogan['text'] ?? slogan['sloganText'] ?? slogan['title'] ?? '').toString();
                if (title.isEmpty) return const SizedBox.shrink();
                final sub = (slogan['subText'] ?? slogan['subtext'] ?? slogan['description'] ?? '').toString();
                return Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF071C54), AppTheme.royalBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.saffronGold.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.saffronGold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'WEEKLY SLOGAN',
                          style: TextStyle(
                            color: Color(0xFF071C54),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (sub.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          sub,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

            // Custom Homepage Studio Sections (from admin Homepage Studio)
            ...configProv.config.customHomepageSections.map((sec) {
              final isNavy = sec.bgStyle == 'navy';
              final bgColor = isNavy
                  ? AppTheme.royalBlue
                  : sec.bgStyle == 'gold'
                      ? const Color(0xFFFBF3DB)
                      : sec.bgStyle == 'white'
                          ? Colors.white
                          : const Color(0xFFFAF6EE);
              final fgColor = isNavy ? Colors.white : AppTheme.royalBlue;
              return Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sec.badge.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.saffronGold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          sec.badge.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF071C54),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (sec.title.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        sec.title,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    if (sec.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        sec.subtitle,
                        style: TextStyle(
                          color: isNavy ? Colors.white70 : AppTheme.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),

            // 6. Signature Best Sellers (Managed by Admin Mobile View)
            if (mobile.bestsellers.enabled) ...[
              SectionHeader(
                title: mobile.bestsellers.title.isNotEmpty
                    ? mobile.bestsellers.title
                    : 'Signature Best Sellers',
                subtitle: mobile.bestsellers.tag.isNotEmpty
                    ? mobile.bestsellers.tag
                    : 'Handcrafted Daily with Pure Desi Ghee',
                actionText: mobile.bestsellers.viewAllText.isNotEmpty
                    ? mobile.bestsellers.viewAllText
                    : 'See All',
                onAction: () {
                  prodProv.setCategory('sweets');
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ShopScreen()),
                  );
                },
              ),
              // If Admin configured custom bestseller items in Mobile View
              if (mobile.bestsellers.items.isNotEmpty)
                Builder(
                  builder: (context) {
                    final activeBestsellerItems =
                        mobile.bestsellers.items.where((item) {
                      if (prodProv.products.isNotEmpty) {
                        final match = prodProv.products
                            .where((p) =>
                                (p.slug == item.slug ||
                                    p.id == item.productId) &&
                                p.isActive)
                            .firstOrNull;
                        if (match == null) return false;
                      }
                      return true;
                    }).toList();

                    if (activeBestsellerItems.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: activeBestsellerItems.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemBuilder: (context, index) {
                        final item = activeBestsellerItems[index];
                        return _MobileBestsellerCard(
                          item: item,
                          primaryColor: primaryColor,
                          accentColor: accentColor,
                          onTap: () {
                            final match = prodProv.products
                                .where((p) =>
                                    (p.slug == item.slug ||
                                        p.id == item.productId) &&
                                    p.isActive)
                                .firstOrNull;
                            if (match != null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        ProductDetailScreen(product: match)),
                              );
                            }
                          },
                          onAddToCart: () {
                            final match = prodProv.products
                                .where((p) =>
                                    (p.slug == item.slug ||
                                        p.id == item.productId) &&
                                    p.isActive)
                                .firstOrNull;
                            if (match != null && match.defaultVariant != null) {
                              cartProv.addItem(match, match.defaultVariant!);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Added ${item.name} to cart!'),
                                  backgroundColor: primaryColor,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      },
                    );
                  },
                )
              else if (prodProv.bestsellers.isNotEmpty)
                GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: prodProv.bestsellers.take(4).length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final prod = prodProv.bestsellers[index];
                    return ProductCard(
                      product: prod,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailScreen(product: prod)),
                        );
                      },
                      onAddToCart: () {
                        final variant = prod.defaultVariant;
                        if (variant != null) {
                          cartProv.addItem(prod, variant);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added ${prod.name} to cart!'),
                              backgroundColor: primaryColor,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              const SizedBox(height: 24),
            ],

            // 7. Quick Taste Match Quiz Banner (Managed by Admin Mobile View)
            if (mobile.tasteQuizBanner.enabled &&
                mobile.tasteQuizBanner.title.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TasteQuizScreen()),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor.withValues(alpha: 0.95),
                          const Color(0xFF162B68),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: accentColor.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child:
                              const Text('🎯', style: TextStyle(fontSize: 24)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (mobile.tasteQuizBanner.tag.isNotEmpty)
                                Text(
                                  mobile.tasteQuizBanner.tag.toUpperCase(),
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              Text(
                                mobile.tasteQuizBanner.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (mobile
                                  .tasteQuizBanner.description.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  mobile.tasteQuizBanner.description,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 11,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const TasteQuizScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentColor,
                            foregroundColor: primaryColor,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            mobile.tasteQuizBanner.buttonText.isNotEmpty
                                ? mobile.tasteQuizBanner.buttonText
                                : 'Start Quiz',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // 8. 75-Year Heritage Journey Stats (Managed by Admin Mobile View)
            if (mobile.journeyStats.enabled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      mouseCursor: SystemMouseCursors.click,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.stars, color: accentColor, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    mobile.journeyStats.tag.isNotEmpty
                                        ? mobile.journeyStats.tag.toUpperCase()
                                        : 'A LEGACY OF TRUST',
                                    style: TextStyle(
                                      color: accentColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(
                                    'Our Story',
                                    style: TextStyle(
                                      color: accentColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.arrow_forward_ios, color: accentColor, size: 11),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            mobile.journeyStats.title.isNotEmpty
                                ? mobile.journeyStats.title
                                : 'A Journey Of 75 Years',
                            style: const TextStyle(
                              color: Color(0xFFFDFBF7),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (mobile.journeyStats.description.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              mobile.journeyStats.description,
                              style: const TextStyle(
                                color: Color(0xFFD1D5DB),
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          // Dynamic Stats Grid
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: mobile.journeyStats.stats.map((st) {
                              return Column(
                                children: [
                                  Text(
                                    st.value,
                                    style: TextStyle(
                                      color: accentColor,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    st.label,
                                    style: const TextStyle(
                                      color: Color(0xFFD1D5DB),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ],

            // 9. Flagship Outlets Section (Managed by Admin Mobile View)
            if (mobile.outletsSection.enabled &&
                mobile.outletsSection.stores.isNotEmpty) ...[
              SectionHeader(
                title: mobile.outletsSection.title.isNotEmpty
                    ? mobile.outletsSection.title
                    : 'Our Flagship Stores',
                subtitle: mobile.outletsSection.tag.isNotEmpty
                    ? mobile.outletsSection.tag
                    : 'Visit Us',
                actionText: 'View All',
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StoresScreen()),
                  );
                },
              ),
              SizedBox(
                height: 110,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: mobile.outletsSection.stores.length,
                  itemBuilder: (context, index) {
                    final store = mobile.outletsSection.stores[index];
                    return Container(
                      width: 260,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderLight),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.storefront,
                                  color: primaryColor, size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  store.name,
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            store.address,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10.5,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            store.timings,
                            style: TextStyle(
                              color: primaryColor.withValues(alpha: 0.8),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Artisanal Hero Card ───────────────────────────────────────────────────────
class _ArtisanalHeroCard extends StatelessWidget {
  final MobileHeroConfig hero;
  final Color primaryColor;
  final Color accentColor;
  final VoidCallback onTap;

  const _ArtisanalHeroCard({
    required this.hero,
    required this.primaryColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: SweetImage(
                imageUrl: hero.imageUrl,
                fit: BoxFit.cover,
                fallbackAsset: 'assets/images/heritage-hero-banner.png',
              ),
            ),
            // Gradient Overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColor.withValues(alpha: 0.95),
                      primaryColor.withValues(alpha: 0.75),
                      primaryColor.withValues(alpha: 0.35),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 70), // Spacing for hero visual
                  if (hero.badge.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accentColor),
                      ),
                      child: Text(
                        '👑 ${hero.badge}',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (hero.tag.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      hero.tag.toUpperCase(),
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    hero.title,
                    style: const TextStyle(
                      color: Color(0xFFFDFBF7),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.15,
                    ),
                  ),
                  if (hero.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      hero.description,
                      style: const TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 12,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: onTap,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: primaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 9),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              hero.buttonText.isNotEmpty
                                  ? hero.buttonText
                                  : 'Order Now',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward, size: 14),
                          ],
                        ),
                      ),
                      if (hero.priceText.isNotEmpty) ...[
                        const SizedBox(width: 14),
                        RichText(
                          text: TextSpan(
                            text: hero.priceText,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                            children: [
                              if (hero.weightText.isNotEmpty)
                                TextSpan(
                                  text: ' ${hero.weightText}',
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 11,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Delicacies Marquee Ticker ────────────────────────────────────────────────
class _MarqueeTicker extends StatelessWidget {
  final List<String> items;
  final Color accentColor;
  final Color primaryColor;
  final Function(String) onTapItem;

  const _MarqueeTicker({
    required this.items,
    required this.accentColor,
    required this.primaryColor,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3EF),
        border: Border.symmetric(
          horizontal: BorderSide(color: primaryColor.withValues(alpha: 0.08)),
        ),
      ),
      child: SizedBox(
        height: 32,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return GestureDetector(
              onTap: () => onTapItem(item),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('★',
                        style: TextStyle(color: accentColor, fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      item,
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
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

// ─── Mobile Bestseller Card ───────────────────────────────────────────────────
class _MobileBestsellerCard extends StatelessWidget {
  final MobileBestsellerItem item;
  final Color primaryColor;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  const _MobileBestsellerCard({
    required this.item,
    required this.primaryColor,
    required this.accentColor,
    required this.onTap,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with Badge
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SweetImage(
                        imageUrl: item.imageUrl,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  if (item.badge.isNotEmpty)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.badge.toUpperCase(),
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 8.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              style: TextStyle(
                color: primaryColor,
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (item.sublabel.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                item.sublabel,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RichText(
                  text: TextSpan(
                    text: '₹${item.price.toInt()}',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    children: [
                      if (item.weight.isNotEmpty)
                        TextSpan(
                          text: ' ${item.weight}',
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 9.5,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                    ],
                  ),
                ),
                Tooltip(
                  message: 'Add to Cart',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: onAddToCart,
                    child: Container(
                      height: 28,
                      width: 28,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Center(
                        child: Icon(Icons.add, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
