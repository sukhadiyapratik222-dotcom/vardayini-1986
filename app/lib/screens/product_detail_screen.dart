import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/config_provider.dart';
import '../providers/product_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/sweet_image.dart';
import 'cart_screen.dart';
import 'login_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final PageController _pageController;
  int _currentSlideIndex = 0;
  late List<String> _galleryImages;

  late ProductModel _liveProduct;
  late ProductVariantModel _selectedVariant;
  late List<ProductVariantModel> _displayVariants;
  int _quantity = 1;
  bool _isTastingNotesExpanded = true;
  bool _isGiftBoxWrapped = false;
  bool _isAddedFeedback = false;
  bool _isLoadingDetail = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _liveProduct = widget.product;
    _syncFromProduct(_liveProduct);
    _fetchLiveProduct();
  }

  void _syncFromProduct(ProductModel p) {
    _galleryImages = [p.imageUrl];
    final activeVariants = p.variants.where((v) => v.isActive).toList();
    final sourceVariants = activeVariants.isNotEmpty ? activeVariants : p.variants;
    if (sourceVariants.isNotEmpty) {
      _displayVariants = sourceVariants;
      _selectedVariant = _displayVariants.firstWhere(
        (v) => v.isDefault,
        orElse: () => _displayVariants.first,
      );
    } else {
      final fallback = ProductVariantModel(
        id: p.id,
        productId: p.id,
        weight: 'Standard Pack',
        price: p.displayPrice,
        stock: 0,
        isDefault: true,
        isActive: p.isActive,
      );
      _displayVariants = [fallback];
      _selectedVariant = fallback;
    }
  }

  Future<void> _fetchLiveProduct() async {
    if (_liveProduct.slug.isEmpty) {
      if (mounted) setState(() => _isLoadingDetail = false);
      return;
    }
    try {
      final res = await ApiService().getProductBySlug(_liveProduct.slug);
      final raw = res['product'];
      if (raw is Map && mounted) {
        final updated = ProductModel.fromJson(Map<String, dynamic>.from(raw));
        final oldVariantId = _selectedVariant.id;
        setState(() {
          _liveProduct = updated;
          _syncFromProduct(updated);
          final match = _displayVariants.where((v) => v.id == oldVariantId);
          if (match.isNotEmpty) _selectedVariant = match.first;
          _isLoadingDetail = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingDetail = false);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleAddToCart() async {
    if (_selectedVariant.stock <= 0 || !_liveProduct.isActive) return;
    final cartProv = context.read<CartProvider>();
    final ok = await cartProv.addItem(_liveProduct, _selectedVariant, quantity: _quantity);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cartProv.error ?? 'Could not add item to cart'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() {
      _isAddedFeedback = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added $_quantity x ${_liveProduct.name} (${_selectedVariant.weight}) to cart!',
        ),
        backgroundColor: AppTheme.royalBlue,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'VIEW CART',
          textColor: AppTheme.saffronGold,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CartScreen()),
            );
          },
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          _isAddedFeedback = false;
        });
      }
    });
  }

  Future<void> _showWriteReviewDialog() async {
    final authProv = context.read<AuthProvider>();
    if (!authProv.isAuthenticated) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    int selectedRating = 5;
    final commentCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Write a Review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= selectedRating ? Icons.star : Icons.star_border,
                      color: AppTheme.saffronGold,
                    ),
                    onPressed: () => setModalState(() => selectedRating = star),
                  );
                }),
              ),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Your Review',
                  hintText: 'How did you like the freshness & taste?',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !mounted) return;
    final comment = commentCtrl.text.trim();
    if (comment.length < 3) return;
    final res = await ApiService().postReview(
      productId: _liveProduct.id,
      rating: selectedRating,
      comment: comment,
    );
    if (!mounted) return;
    if (res['review'] != null || res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you for your review!'), backgroundColor: AppTheme.success),
      );
      _fetchLiveProduct();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['error']?.toString() ?? 'Could not submit review'), backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final configProv = context.watch<ConfigProvider>();
    final wishlistProv = context.watch<WishlistProvider>();
    final primaryColor = configProv.primaryColor;
    final accentColor = configProv.accentColor;

    final unitPrice = _selectedVariant.effectivePrice;
    final totalPrice = unitPrice * _quantity;
    final originalPrice = (_selectedVariant.discountedPrice != null &&
            _selectedVariant.discountedPrice! < _selectedVariant.price)
        ? _selectedVariant.price
        : null;
    final discountPercent = (originalPrice != null && originalPrice > unitPrice)
        ? (((originalPrice - unitPrice) / originalPrice) * 100).round()
        : 0;
    final isAvailable = _liveProduct.isActive && _selectedVariant.stock > 0;
    final isWishlisted = wishlistProv.isWishlisted(_liveProduct.id);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            border: const Border(
              bottom: BorderSide(color: AppTheme.borderLight),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: primaryColor),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Text(
                    'Product Detail',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isWishlisted ? Icons.favorite : Icons.favorite_border,
                      color: isWishlisted ? AppTheme.error : primaryColor,
                    ),
                    tooltip: 'Wishlist',
                    onPressed: () async {
                      final ok = await wishlistProv.toggle(_liveProduct);
                      if (!context.mounted) return;
                      if (!ok && wishlistProv.error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(wishlistProv.error!),
                            action: SnackBarAction(
                              label: 'LOGIN',
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              // 1. Hero Gallery Carousel
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 1.15,
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _galleryImages.length,
                          onPageChanged: (idx) {
                            setState(() => _currentSlideIndex = idx);
                          },
                          itemBuilder: (context, index) {
                            return SweetImage(
                              imageUrl: _galleryImages[index],
                              fit: BoxFit.cover,
                            );
                          },
                        ),
                      ),

                      // Status Ribbons & Badges
                      Positioned(
                        top: 14,
                        left: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Text(
                                widget.product.badge ?? '100% Shuddh Desi Ghee',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppTheme.goldSoft.withValues(alpha: 0.95),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Text(
                                'Kalol Karigar Heritage',
                                style: TextStyle(
                                  color: AppTheme.goldDark,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Carousel Dots
                      Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_galleryImages.length, (idx) {
                            final isActive = _currentSlideIndex == idx;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: isActive ? 12 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: isActive ? primaryColor : AppTheme.borderLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 2. Category, Rating & Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (_liveProduct.categoryName ?? 'Artisanal Mithai & Farsan').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: AppTheme.goldDark,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.goldSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, size: 14, color: AppTheme.goldDark),
                        const SizedBox(width: 4),
                        Text(
                          _liveProduct.avgRating > 0
                              ? _liveProduct.avgRating.toStringAsFixed(1)
                              : 'New',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.royalBlue,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${_liveProduct.reviews.length} reviews)',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                _liveProduct.name,
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 10),

              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    Formatters.formatInr(unitPrice),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                    ),
                  ),
                  if (originalPrice != null) ...[
                    const SizedBox(width: 10),
                    Text(
                      Formatters.formatInr(originalPrice),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (discountPercent > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: AppTheme.goldSoft,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: accentColor.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        'Save $discountPercent% Offer',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.goldDark,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: isAvailable ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _isLoadingDetail
                            ? 'Checking stock...'
                            : (isAvailable
                                ? 'In Stock (${_selectedVariant.stock} left)'
                                : 'Out of Stock'),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isAvailable ? AppTheme.success : AppTheme.error,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // Dietary & Quality Tags
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  '100% Shuddh Desi Ghee',
                  'No Preservatives',
                  'Fresh Daily Roast',
                  'Authentic Kalol Recipe',
                ].map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.royalBlueSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 11,
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 22),

              // 3. Collection / Pack Size Selector (3 Tiers)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select Pack Weight',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textMain,
                    ),
                  ),
                  Text(
                    '${_selectedVariant.packName} (${_selectedVariant.weight})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Row(
                children: _displayVariants.map((variant) {
                  final isSelected = variant.id == _selectedVariant.id;
                  final isBestSeller = variant.isDefault || variant.packName == 'Classic Pack';

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () {
                          setState(() => _selectedVariant = variant);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected ? primaryColor : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? primaryColor : AppTheme.borderLight,
                              width: isSelected ? 2 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    variant.packName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? Colors.white : AppTheme.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    variant.weight,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isSelected ? Colors.white70 : AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    Formatters.formatInr(variant.effectivePrice),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: isSelected ? accentColor : primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              if (isBestSeller)
                                Positioned(
                                  top: -20,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accentColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'BEST SELLER',
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // 4. Quantity Stepper
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quantity',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textMain,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Handcrafted fresh in bhati daily',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.royalBlueSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove, size: 16, color: primaryColor),
                            onPressed: () {
                              if (_quantity > 1) {
                                setState(() => _quantity--);
                              }
                            },
                          ),
                          Text(
                            '$_quantity',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.add, size: 16, color: primaryColor),
                            onPressed: () {
                              final maxQty = _selectedVariant.stock > 0 ? _selectedVariant.stock : 1;
                              if (_quantity < maxQty) {
                                setState(() => _quantity++);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 5. Tasting Notes & Karigar Quality Breakdown Accordion
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() => _isTastingNotesExpanded = !_isTastingNotesExpanded);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.verified, color: accentColor, size: 20),
                                const SizedBox(width: 10),
                                const Text(
                                  'Tasting Notes & Karigar Quality',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              _isTastingNotesExpanded ? Icons.expand_less : Icons.expand_more,
                              color: AppTheme.textMain,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_isTastingNotesExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.product.description ??
                                  'Prepared with pure cow desi ghee, premium cashews, and traditional khoya. Handcrafted daily in our Kalol workshop following time-honored karigar recipes.',
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Quality profile bars matching theme
                            _buildFlavorBar('Pure Desi Ghee Richness', 0.85, accentColor),
                            const SizedBox(height: 8),
                            _buildFlavorBar('Dry Fruit & Nut Density', 0.75, primaryColor),
                            const SizedBox(height: 8),
                            _buildFlavorBar('Traditional Sweetness Balance', 0.50, AppTheme.goldDark),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 6 & 7. Live Store Pairings & Authentic Customer Reviews
              if (context.watch<ProductProvider>().products.any((p) => p.id != _liveProduct.id)) ...[
                const Text(
                  'Pair With Fresh Delicacies',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textMain),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 170,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: context
                        .watch<ProductProvider>()
                        .products
                        .where((p) => p.id != _liveProduct.id)
                        .take(4)
                        .map((p) => GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p)),
                              ),
                              child: _buildPairingCard(
                                title: p.name,
                                subtitle: Formatters.formatInr(p.displayPrice),
                                imageUrl: p.imageUrl,
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Customer Reviews (${_liveProduct.reviews.length})',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textMain),
                  ),
                  TextButton.icon(
                    onPressed: _showWriteReviewDialog,
                    icon: const Icon(Icons.rate_review_outlined, size: 16),
                    label: const Text('Write Review', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_liveProduct.reviews.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: const Text(
                    'No customer reviews yet. Order & share your honest experience!',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                  ),
                )
              else
                ..._liveProduct.reviews.take(5).map((rev) {
                  final rating = (rev['rating'] as num?)?.toInt() ?? 5;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < rating ? Icons.star : Icons.star_border,
                                  size: 14,
                                  color: AppTheme.saffronGold,
                                ),
                              ),
                            ),
                            Text(
                              rev['userName']?.toString() ?? 'Customer',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          rev['comment']?.toString() ?? '',
                          style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppTheme.textMain),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),

          // 8. Sticky Bottom Purchase Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.98),
                border: const Border(
                  top: BorderSide(color: AppTheme.borderLight),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // Gift Wrap Toggle Button
                    InkWell(
                      onTap: () {
                        setState(() => _isGiftBoxWrapped = !_isGiftBoxWrapped);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isGiftBoxWrapped
                                  ? 'Traditional festival gift packaging added!'
                                  : 'Gift packaging removed',
                            ),
                            backgroundColor: primaryColor,
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _isGiftBoxWrapped ? AppTheme.goldSoft : AppTheme.royalBlueSoft,
                          border: Border.all(
                            color: _isGiftBoxWrapped ? accentColor : AppTheme.borderLight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.card_giftcard,
                          color: _isGiftBoxWrapped ? AppTheme.goldDark : primaryColor,
                          size: 22,
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Add to Cart Button
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isAvailable ? primaryColor : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const StadiumBorder(),
                          elevation: isAvailable ? 2 : 0,
                        ),
                        onPressed: isAvailable ? _handleAddToCart : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              !_liveProduct.isActive
                                  ? 'Currently Unavailable'
                                  : _selectedVariant.stock <= 0
                                      ? 'Out of Stock'
                                      : _isAddedFeedback
                                          ? 'Added to Cart!'
                                          : 'Add to Cart — ${Formatters.formatInr(totalPrice)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.2,
                              ),
                            ),
                            if (isAvailable) ...[
                              const SizedBox(width: 8),
                              Icon(
                                _isAddedFeedback ? Icons.check : Icons.shopping_bag_outlined,
                                color: accentColor,
                                size: 18,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlavorBar(String label, double percentage, Color barColor) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMain,
              ),
            ),
            Text(
              '${(percentage * 100).toInt()}%',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percentage,
            minHeight: 6,
            backgroundColor: AppTheme.royalBlueSoft,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }

  Widget _buildPairingCard({
    required String title,
    required String subtitle,
    required String imageUrl,
  }) {
    return Container(
      width: 155,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 1.35,
              child: SweetImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMain,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppTheme.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
