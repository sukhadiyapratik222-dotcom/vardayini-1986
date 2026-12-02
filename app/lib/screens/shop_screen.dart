import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/config_provider.dart';
import '../providers/product_provider.dart';
import '../utils/theme.dart';
import '../widgets/category_pill.dart';
import '../widgets/empty_state.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prodProv = context.read<ProductProvider>();
      if (prodProv.products.isEmpty && !prodProv.isLoading) {
        prodProv.fetchProducts();
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 250) {
      context.read<ProductProvider>().loadMoreProducts();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _sortLabel(String sort) {
    switch (sort) {
      case 'price_asc':
        return 'Price: Low to High';
      case 'price_desc':
        return 'Price: High to Low';
      case 'newest':
        return 'Newest First';
      default:
        return 'Featured';
    }
  }

  @override
  Widget build(BuildContext context) {
    final prodProv = context.watch<ProductProvider>();
    final configProv = context.watch<ConfigProvider>();
    final cartProv = context.read<CartProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: const Text('Mithai & Farsan Catalog'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort, color: AppTheme.royalBlue),
            tooltip: 'Sort Products',
            initialValue: prodProv.currentSort,
            onSelected: (val) => prodProv.setSort(val),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'default', child: Text('Featured')),
              PopupMenuItem(value: 'price_asc', child: Text('Price: Low to High')),
              PopupMenuItem(value: 'price_desc', child: Text('Price: High to Low')),
              PopupMenuItem(value: 'newest', child: Text('Newest First')),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => prodProv.setSearchQuery(val),
              decoration: InputDecoration(
                hintText: 'Search Kaju Katli, Ladoo, Khaman...',
                hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: AppTheme.royalBlue, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          prodProv.setSearchQuery('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category selector pills
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: configProv.categories.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return CategoryPill(
                    label: 'All Sweets',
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

          if (prodProv.currentSort != 'default' || prodProv.totalProducts > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    prodProv.totalProducts > 0
                        ? 'Showing ${prodProv.products.length} of ${prodProv.totalProducts} items'
                        : '${prodProv.products.length} items',
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                  ),
                  Text(
                    _sortLabel(prodProv.currentSort),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.royalBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          if (prodProv.error != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AppTheme.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      prodProv.error!,
                      style: const TextStyle(fontSize: 12, color: AppTheme.error),
                    ),
                  ),
                  TextButton(
                    onPressed: () => prodProv.fetchProducts(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),

          // Products Grid View with Pull-to-Refresh & Pagination
          Expanded(
            child: prodProv.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.royalBlue))
                : prodProv.products.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No Sweets Found',
                        message: prodProv.error ?? 'Try clearing filters or searching another handcrafted sweet.',
                        buttonText: prodProv.error != null ? 'Retry' : 'Reset Filters',
                        onButtonPressed: () {
                          _searchController.clear();
                          prodProv.fetchProducts(category: 'all', search: '', sort: 'default');
                        },
                      )
                    : RefreshIndicator(
                        onRefresh: () => prodProv.fetchProducts(),
                        color: AppTheme.royalBlue,
                        child: CustomScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.all(16),
                              sliver: SliverGrid(
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.64,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final prod = prodProv.products[index];
                                    return ProductCard(
                                      product: prod,
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ProductDetailScreen(product: prod),
                                          ),
                                        );
                                      },
                                      onAddToCart: () async {
                                        final v = prod.defaultVariant;
                                        if (v == null || !prod.inStock) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Currently out of stock'),
                                              backgroundColor: AppTheme.error,
                                            ),
                                          );
                                          return;
                                        }
                                        final ok = await cartProv.addItem(prod, v);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              ok
                                                  ? '${prod.name} added to cart!'
                                                  : (cartProv.error ?? 'Could not add to cart'),
                                            ),
                                            duration: const Duration(seconds: 2),
                                            backgroundColor: ok ? AppTheme.royalBlue : AppTheme.error,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  childCount: prodProv.products.length,
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: prodProv.isLoadingMore
                                    ? const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(color: AppTheme.royalBlue),
                                        ),
                                      )
                                    : prodProv.hasMore
                                        ? Center(
                                            child: OutlinedButton(
                                              onPressed: () => prodProv.loadMoreProducts(),
                                              child: const Text('Load More Sweets'),
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
