import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../utils/theme.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';
import 'profile_screen.dart';

class ArtisanProductItem {
  final int id;
  final String name;
  final String category;
  final String categorySlug;
  final String badge;
  final String weight;
  final double price;
  final String imageUrl;
  final List<String> dietary;
  final String description;

  const ArtisanProductItem({
    required this.id,
    required this.name,
    required this.category,
    required this.categorySlug,
    required this.badge,
    required this.weight,
    required this.price,
    required this.imageUrl,
    required this.dietary,
    required this.description,
  });

  ProductModel toProductModel() {
    return ProductModel(
      id: id,
      name: name,
      slug: name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
      description: description,
      badge: badge,
      rawImageUrl: imageUrl,
      categoryName: category,
      categorySlug: categorySlug,
      isBestseller: badge.toLowerCase().contains('bestseller'),
      isSpecial: true,
      isActive: true,
      variants: [
        ProductVariantModel(
          id: id * 100 + 1,
          productId: id,
          weight: weight,
          price: price,
          stock: 50,
          isDefault: true,
        ),
      ],
    );
  }
}

class ArtisanCatalogScreen extends StatefulWidget {
  final bool isEmbedded;

  const ArtisanCatalogScreen({super.key, this.isEmbedded = false});

  @override
  State<ArtisanCatalogScreen> createState() => _ArtisanCatalogScreenState();
}

class _ArtisanCatalogScreenState extends State<ArtisanCatalogScreen> {
  // Theme palette matching Vardayini Sweets AppTheme
  static const Color primaryColor = AppTheme.royalBlue;
  static const Color secondaryColor = AppTheme.saffronGold;
  static const Color surfaceColor = AppTheme.canvas;
  static const Color surfaceContainer = AppTheme.royalBlueSoft;
  static const Color surfaceContainerHigh = Color(0xFFDFE9FD);
  static const Color onSurface = AppTheme.textMain;
  static const Color onSurfaceVariant = AppTheme.textMuted;

  String _selectedCategory = 'all';
  String _selectedSort = 'Featured Batch';
  final Set<String> _selectedDietary = {};
  double _maxPrice = 50.0;
  bool _showMore = false;
  final Set<int> _recentlyAddedIds = {};

  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  final List<ArtisanProductItem> _initialProducts = const [
    ArtisanProductItem(
      id: 901,
      name: 'Ruby Citrus Pâtes',
      category: 'Pâtes de Fruits',
      categorySlug: 'gummies-pates',
      badge: 'Seasonal',
      weight: '150g / 10 pcs',
      price: 18.50,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuB7iPXuLUi77YqpJ9_q9n0-XK4YzzBLLnML6NVTzC7tLjDdz3rZXe_GAJNhhGnvlr8iAqb8ikuWl7Gb9zsmMHjI2th2fE4NH5p2L4cZcIixEvfqBBezPg8EJGmxJTvRT57tcCm-A_lhW9mf0mluEnwOsBtZoeo_ul7H2GwW1uxKY9i7-Hf9LpN9ddYq-WWlfciPY92WWImdu0mvs3x2xzLCYl5WTmLHG3fxp2qX9Ezl',
      dietary: ['Plant-Based', 'Gluten-Free'],
      description:
          'Ruby pink citrus pâtes de fruits dusted with fine caster sugar, highlighting translucent fruit jelly texture.',
    ),
    ArtisanProductItem(
      id: 902,
      name: 'Brittany Sea Salt',
      category: 'Artisan Truffles',
      categorySlug: 'artisan-truffles',
      badge: 'Bestseller',
      weight: '180g / 12 pcs',
      price: 24.00,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuAXl_HGg_rXEXB-V4DSH9TJLOp_-imex9q0UUNXf8-eu-ejNv-T4WskOmYNvWzF1LVwBgXtLd_6MeRpNkwhiM6rkoGOxIsy5fpYMNdqARrPKof4aRG2WVKpfJ1-pgXfb-IleMup9e8ApG_ZPC4HDH2S_c4Y2US4-E3fSTjT-LI1FPXRHtPTfRBFknHTY8giL0LVmuCs2rwysoZZlyjLsL3ps4TM0rClHbnXB8xKkp5-',
      dietary: ['Gluten-Free', 'Alcohol-Free'],
      description:
          'Gourmet dark chocolate bonbons infused with Brittany sea salt crystals, glossy shell with fine gold leaf dusting.',
    ),
    ArtisanProductItem(
      id: 903,
      name: 'Uji Matcha Prismatic',
      category: 'Matcha & Yuzu',
      categorySlug: 'artisan-truffles',
      badge: 'Single Origin',
      weight: '140g / 9 pcs',
      price: 22.00,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuAkp8Y0epOkPfEAK_IL8pmK5J3UZL9jDPzm3XIaTayUSvauGh03f5czcfdff1ObewfjdJHEAUib2MSIJdIQrPI-MN3dZ4O1odUuSSOmKziMRkWxrOa1fnJsKK2V6CvPd2nXRLOip8mX1v-K9WdVoi_99jZ-jG3YEsi2l6eQ5khFXtDOAdRkqWQKUYy0SWUtNPDerOqwHRfUV95NXCJxSHcbkeR2eoBj1eto_AThcl7u',
      dietary: ['Gluten-Free'],
      description:
          'Vibrant emerald green ceremonial Uji matcha and bright yuzu prismatic molded chocolates with geometric facets.',
    ),
    ArtisanProductItem(
      id: 904,
      name: 'Cloud Guimauves',
      category: 'Guimauves',
      categorySlug: 'gummies-pates',
      badge: 'Batch No. 04',
      weight: '120g / 12 pcs',
      price: 14.50,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuDFPpAqGm3Er1Pec2QsYNfRI8bPOl48Ru99ZTI3dpBKzEgyyc_mVu2YYbKo2YTfPgFu4ZCf4RwGYVqVA4JtfCw7uDDYM0mOBOGxxN5N7Q6GjVa1PPcvBc95V-2aHTB4JaRNMsM01iy7RxDGYi682QjYfzME39za_yn_gvSR0dlSK8uS1t41hnsJQGEdLJexbau9pb9Ul5FkgiW3qhedO986Y51oiWJ7iYov2o8g7X1X',
      dietary: ['Nut-Free', 'Alcohol-Free'],
      description:
          'Fluffy artisanal cloud guimauves marshmallows dusted lightly with Madagascar vanilla bean powder.',
    ),
    ArtisanProductItem(
      id: 905,
      name: 'Brut Rosé Fizzy',
      category: 'Fizzy Confections',
      categorySlug: 'caramels',
      badge: 'Limited',
      weight: '200g bag',
      price: 16.00,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuAV35GYFDqStAgaOIYbw4etGHKHYm2unSaGCmA_2RPZ2YaBne0_qD0TNJgqVOkT8Aq891_an5BXFDYmoVSCp0ePwdz-V2n4qo-DA52laoUK0mbepnaqPkIseMWcv1EM2_OU9e6RA_X9IcBXK9GGYW9Q4u_ctPqS0iMli0sswRUC6OlGqobeCFBea1W8_KceeUMez5OgIy6IMdh-yzT-pt8C8KGz4klT8EKonetSNtJE',
      dietary: ['Plant-Based', 'Nut-Free'],
      description:
          'Sparkling rose colored fizzy bonbons infused with champagne extract and natural berry acids.',
    ),
    ArtisanProductItem(
      id: 906,
      name: 'Bronte Pistachio Bark',
      category: 'Chocolate Bark',
      categorySlug: 'artisan-truffles',
      badge: 'Artisan Bark',
      weight: '220g slab',
      price: 19.50,
      imageUrl:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuB0zXIbG_gdpeL3ZuWsvUczH9W9ZyhYa-HYcs66cpa1JpppBc-cEqH1RHwJNWsh7AZ5d_lLMxLjyN5CxcNFvWbc79t-3iRbsLQM0M0N_P10p7abo4Q6vSDegtjvMIlhEP6lXASjRujehnsYvB9_6TR70WTwJJKMeBrp5_SW6P4A5x05_nsqYEJyzSlhaKr5zD4LZ23EFnpVfuhRJAmpZv7XuUoLH0uRN2sMlieawTV1',
      dietary: ['Gluten-Free'],
      description:
          'Rich white chocolate bark studded generously with vibrant green Bronte pistachios and dried edible rose petals.',
    ),
  ];

  final List<ArtisanProductItem> _additionalProducts = const [
    ArtisanProductItem(
      id: 907,
      name: 'Salted Butter Caramels',
      category: 'Caramels',
      categorySlug: 'caramels',
      badge: 'Artisan',
      weight: '160g / 14 pcs',
      price: 15.00,
      imageUrl:
          'https://images.unsplash.com/photo-1549007994-cb92caebd54b?w=600&auto=format&fit=crop&q=80',
      dietary: ['Nut-Free', 'Gluten-Free'],
      description: 'Slow-cooked fleur de sel butter caramels wrapped in artisanal parchment.',
    ),
    ArtisanProductItem(
      id: 908,
      name: 'Grand Luxury Gift Box',
      category: 'Gift Hampers',
      categorySlug: 'gift-hampers',
      badge: 'Curated',
      weight: '500g / 32 pcs',
      price: 48.00,
      imageUrl:
          'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=600&auto=format&fit=crop&q=80',
      dietary: ['Alcohol-Free'],
      description: 'Prestige gift collection containing artisan pralines, truffles, and fruit pâtes.',
    ),
    ArtisanProductItem(
      id: 909,
      name: 'Dark Orange Ganache',
      category: 'Artisan Truffles',
      categorySlug: 'artisan-truffles',
      badge: 'Single Origin',
      weight: '150g / 10 pcs',
      price: 21.00,
      imageUrl:
          'https://images.unsplash.com/photo-1582293041079-7814c2f12063?w=600&auto=format&fit=crop&q=80',
      dietary: ['Gluten-Free', 'Alcohol-Free'],
      description: '70% dark single origin cocoa shell filled with zesty candied orange ganache.',
    ),
    ArtisanProductItem(
      id: 910,
      name: 'Passion Fruit Pâtes',
      category: 'Gummies & Pâtes',
      categorySlug: 'gummies-pates',
      badge: 'Seasonal',
      weight: '140g / 10 pcs',
      price: 17.50,
      imageUrl:
          'https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=600&auto=format&fit=crop&q=80',
      dietary: ['Plant-Based', 'Gluten-Free'],
      description: 'Tropical passion fruit and Alphonso mango gelées dusted with natural cane sugar.',
    ),
    ArtisanProductItem(
      id: 911,
      name: 'Smoked Fleur de Sel Caramel',
      category: 'Caramels',
      categorySlug: 'caramels',
      badge: 'Award Winner',
      weight: '180g / 12 pcs',
      price: 19.00,
      imageUrl:
          'https://images.unsplash.com/photo-1579372786545-d24232daf58c?w=600&auto=format&fit=crop&q=80',
      dietary: ['Nut-Free', 'Gluten-Free'],
      description: 'Rich amber soft caramels infused with gentle alderwood cold smoke and sea salt.',
    ),
    ArtisanProductItem(
      id: 912,
      name: 'Royal Connoisseur Hamper',
      category: 'Gift Hampers',
      categorySlug: 'gift-hampers',
      badge: 'Prestige',
      weight: '850g Hamper',
      price: 49.50,
      imageUrl:
          'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=600&auto=format&fit=crop&q=80',
      dietary: ['Plant-Based', 'Alcohol-Free'],
      description: 'The crowning gift hamper featuring all 12 signature confections.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ArtisanProductItem> get _filteredProducts {
    final all = [..._initialProducts, if (_showMore) ..._additionalProducts];
    return all.where((p) {
      if (_selectedCategory != 'all' && p.categorySlug != _selectedCategory) {
        return false;
      }
      if (p.price > _maxPrice) {
        return false;
      }
      if (_selectedDietary.isNotEmpty) {
        final matchesDietary = _selectedDietary.any((d) => p.dietary.contains(d));
        if (!matchesDietary) return false;
      }
      if (_searchController.text.trim().isNotEmpty) {
        final q = _searchController.text.trim().toLowerCase();
        final matchesQuery = p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q);
        if (!matchesQuery) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        switch (_selectedSort) {
          case 'Price: Low to High':
            return a.price.compareTo(b.price);
          case 'Price: High to Low':
            return b.price.compareTo(a.price);
          case 'Most Popular':
            return b.badge.contains('Bestseller') ? 1 : -1;
          default:
            return a.id.compareTo(b.id);
        }
      });
  }

  void _quickAdd(ArtisanProductItem item) {
    final cartProv = context.read<CartProvider>();
    final model = item.toProductModel();
    final variant = model.defaultVariant;

    if (variant != null) {
      cartProv.addItem(model, variant);
      setState(() {
        _recentlyAddedIds.add(item.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added ${item.name} to bag!'),
          backgroundColor: secondaryColor,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _recentlyAddedIds.remove(item.id);
          });
        }
      });
    }
  }

  void _openFilterDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String tempSort = _selectedSort;
        Set<String> tempDietary = Set.from(_selectedDietary);
        double tempMaxPrice = _maxPrice;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filters & Sort',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: onSurface),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Sort By
                    const Text(
                      'Sort By',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 3.2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: [
                        'Featured Batch',
                        'Price: Low to High',
                        'Price: High to Low',
                        'Most Popular',
                      ].map((s) {
                        final isSel = tempSort == s;
                        return InkWell(
                          onTap: () => setModalState(() => tempSort = s),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSel ? primaryColor : surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              s,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSel ? Colors.white : onSurface,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Dietary Notes
                    const Text(
                      'Dietary Notes',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'Plant-Based',
                        'Gluten-Free',
                        'Alcohol-Free',
                        'Nut-Free',
                      ].map((diet) {
                        final isSel = tempDietary.contains(diet);
                        return FilterChip(
                          label: Text(diet),
                          selected: isSel,
                          onSelected: (val) {
                            setModalState(() {
                              if (val) {
                                tempDietary.add(diet);
                              } else {
                                tempDietary.remove(diet);
                              }
                            });
                          },
                          backgroundColor: surfaceContainer,
                          selectedColor: secondaryColor,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSel ? Colors.white : onSurface,
                          ),
                          shape: const StadiumBorder(),
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Maximum Price Slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Maximum Price',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: onSurface,
                          ),
                        ),
                        Text(
                          '€${tempMaxPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: secondaryColor,
                        thumbColor: secondaryColor,
                        inactiveTrackColor: surfaceContainer,
                      ),
                      child: Slider(
                        value: tempMaxPrice,
                        min: 10,
                        max: 50,
                        divisions: 8,
                        onChanged: (val) => setModalState(() => tempMaxPrice = val),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: surfaceContainer,
                              foregroundColor: onSurface,
                              side: BorderSide.none,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              setModalState(() {
                                tempSort = 'Featured Batch';
                                tempDietary.clear();
                                tempMaxPrice = 50.0;
                              });
                            },
                            child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                              elevation: 2,
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedSort = tempSort;
                                _selectedDietary
                                  ..clear()
                                  ..addAll(tempDietary);
                                _maxPrice = tempMaxPrice;
                              });
                              Navigator.of(context).pop();
                            },
                            child: const Text('Apply Filters', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().itemCount;
    final products = _filteredProducts;

    final content = Scaffold(
      backgroundColor: surfaceColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(_isSearchVisible ? 120 : 64),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor.withValues(alpha: 0.95),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      if (!widget.isEmbedded && Navigator.canPop(context))
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: onSurface),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      const Expanded(
                        child: Text(
                          'Bonbon & Co.',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                            color: onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _isSearchVisible ? Icons.close : Icons.search,
                          color: onSurface,
                        ),
                        onPressed: () {
                          setState(() {
                            _isSearchVisible = !_isSearchVisible;
                            if (!_isSearchVisible) {
                              _searchController.clear();
                            }
                          });
                        },
                      ),
                      IconButton(
                        icon: Badge(
                          isLabelVisible: cartCount > 0,
                          label: Text('$cartCount'),
                          backgroundColor: secondaryColor,
                          textColor: Colors.white,
                          child: const Icon(Icons.shopping_bag_outlined, color: onSurface),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CartScreen()),
                          );
                        },
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ProfileScreen()),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isSearchVisible)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search truffles, pâtes, bonbons...',
                        filled: true,
                        fillColor: surfaceContainer,
                        prefixIcon: const Icon(Icons.search, size: 20, color: onSurfaceVariant),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          // 1. Horizontal Category Chips
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                _buildCategoryChip(
                  icon: Icons.auto_awesome,
                  label: 'All Sweets',
                  slug: 'all',
                ),
                _buildCategoryChip(
                  icon: Icons.cookie_outlined,
                  label: 'Artisan Truffles',
                  slug: 'artisan-truffles',
                ),
                _buildCategoryChip(
                  icon: Icons.eco_outlined,
                  label: 'Gummies & Pâtes',
                  slug: 'gummies-pates',
                ),
                _buildCategoryChip(
                  icon: Icons.icecream_outlined,
                  label: 'Caramels',
                  slug: 'caramels',
                ),
                _buildCategoryChip(
                  icon: Icons.card_giftcard_outlined,
                  label: 'Gift Hampers',
                  slug: 'gift-hampers',
                ),
              ],
            ),
          ),

          // 2. Filter & Sort Action Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${products.length} artisanal creations',
                  style: const TextStyle(
                    fontSize: 13,
                    color: onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                InkWell(
                  onTap: _openFilterDrawer,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: surfaceContainer,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.tune, size: 16, color: onSurface),
                        SizedBox(width: 6),
                        Text(
                          'Filters & Sort',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. Product Grid (2 columns)
          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                children: [
                  const Icon(Icons.search_off, size: 48, color: onSurfaceVariant),
                  const SizedBox(height: 12),
                  const Text(
                    'No confections match your filter',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Try resetting your dietary options or price range',
                    style: TextStyle(fontSize: 13, color: onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () {
                      setState(() {
                        _selectedCategory = 'all';
                        _selectedDietary.clear();
                        _maxPrice = 50.0;
                        _searchController.clear();
                      });
                    },
                    child: const Text('Reset All Filters'),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.65,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemBuilder: (context, index) {
                  final item = products[index];
                  final isRecentlyAdded = _recentlyAddedIds.contains(item.id);

                  return InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            product: item.toProductModel(),
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Image + Badge + Quick Add
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                child: AspectRatio(
                                  aspectRatio: 1.0,
                                  child: Image.network(
                                    item.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: surfaceContainerHigh,
                                      child: const Center(
                                        child: Icon(Icons.cookie, color: secondaryColor, size: 36),
                                      ),
                                    ),
                                    loadingBuilder: (context, child, progress) {
                                      if (progress == null) return child;
                                      return Container(
                                        color: surfaceContainer,
                                        child: const Center(
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),

                              // Top-Left Badge
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: surfaceColor.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    item.badge.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                      color: onSurface,
                                    ),
                                  ),
                                ),
                              ),

                              // Bottom-Right Quick Add Button
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: InkWell(
                                  onTap: () => _quickAdd(item),
                                  borderRadius: BorderRadius.circular(18),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: isRecentlyAdded ? secondaryColor : primaryColor,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.15),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      isRecentlyAdded ? Icons.check : Icons.add,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Text Info
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.category.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: secondaryColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontFamily: 'serif',
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: onSurface,
                                          height: 1.15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.weight,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: onSurfaceVariant,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        '€${item.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

          // 4. Load More Button Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: surfaceContainer,
                    foregroundColor: onSurface,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: const StadiumBorder(),
                    elevation: 1,
                  ),
                  onPressed: () {
                    setState(() {
                      _showMore = !_showMore;
                    });
                  },
                  icon: Icon(_showMore ? Icons.expand_less : Icons.expand_more, size: 20),
                  label: Text(
                    _showMore ? 'Show Fewer Batches' : 'Load More Confections',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _showMore
                      ? 'Showing 12 of 18 artisanal batches'
                      : 'Showing 6 of 18 artisanal batches',
                  style: const TextStyle(
                    fontSize: 12,
                    color: onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return content;
  }

  Widget _buildCategoryChip({
    required IconData icon,
    required String label,
    required String slug,
  }) {
    final isSelected = _selectedCategory == slug;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCategory = slug;
          });
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : surfaceContainer,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : onSurface,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
