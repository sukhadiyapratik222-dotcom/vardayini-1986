import '../utils/constants.dart';

class ProductVariantModel {
  final int id;
  final int productId;
  final String weight;
  final String sku;
  final double price;
  final double? discountedPrice;
  final int stock;
  final String packName;
  final bool isDefault;
  final bool isActive;

  ProductVariantModel({
    required this.id,
    required this.productId,
    required this.weight,
    this.sku = '',
    required this.price,
    this.discountedPrice,
    required this.stock,
    this.packName = 'Standard Pack',
    required this.isDefault,
    this.isActive = true,
  });

  double get effectivePrice => (discountedPrice != null && discountedPrice! > 0) ? discountedPrice! : price;

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) {
    final varStatus = (json['status']?.toString() ?? '').toLowerCase().trim();
    final varInactive = json['is_active'] == 0 ||
        json['is_active'] == false ||
        json['is_active'] == '0' ||
        json['is_active'] == 'false' ||
        json['isActive'] == 0 ||
        json['isActive'] == false ||
        json['isActive'] == '0' ||
        json['isActive'] == 'false' ||
        varStatus == 'inactive';

    return ProductVariantModel(
      id: json['id'] ?? json['variant_id'] ?? json['variantId'] ?? 0,
      productId: json['product_id'] ?? json['productId'] ?? 0,
      weight: json['weight'] ?? json['variant_weight'] ?? json['variantWeight'] ?? '500 g',
      sku: json['sku'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      discountedPrice: (json['discounted_price'] as num?)?.toDouble() ??
          (json['discountedPrice'] as num?)?.toDouble(),
      stock: json['stock'] is int ? json['stock'] : int.tryParse('${json['stock']}') ?? 50,
      packName: json['pack_name'] ?? json['packName'] ?? 'Standard Pack',
      isDefault: json['is_default'] == 1 || json['is_default'] == true || json['isDefault'] == true,
      isActive: !varInactive,
    );
  }
}

class ProductModel {
  final int id;
  final int? categoryId;
  final String name;
  final String slug;
  final String? description;
  final String? badge;
  final String rawImageUrl;
  final String? tags;
  final bool isBestseller;
  final bool isSpecial;
  final bool isActive;
  final String? categoryName;
  final String? categorySlug;
  final double? fromPrice;
  final double? comparePrice;
  final double avgRating;
  final int wishlistCount;
  final List<Map<String, dynamic>> reviews;
  final List<ProductVariantModel> variants;

  ProductModel({
    required this.id,
    this.categoryId,
    required this.name,
    required this.slug,
    this.description,
    this.badge,
    required this.rawImageUrl,
    this.tags,
    required this.isBestseller,
    required this.isSpecial,
    required this.isActive,
    this.categoryName,
    this.categorySlug,
    this.fromPrice,
    this.comparePrice,
    this.avgRating = 0.0,
    this.wishlistCount = 0,
    this.reviews = const [],
    this.variants = const [],
  });

  String get imageUrl => AppConstants.resolveImageUrl(rawImageUrl);

  ProductVariantModel? get defaultVariant {
    if (variants.isEmpty) return null;
    return variants.firstWhere((v) => v.isDefault, orElse: () => variants.first);
  }

  double get displayPrice {
    if (fromPrice != null && fromPrice! > 0) return fromPrice!;
    final v = defaultVariant;
    if (v == null) return 0.0;
    return v.effectivePrice;
  }

  double? get originalPrice {
    if (comparePrice != null && comparePrice! > displayPrice) return comparePrice;
    final v = defaultVariant;
    if (v == null || v.discountedPrice == null || v.discountedPrice! >= v.price) return null;
    return v.price;
  }

  bool get inStock {
    if (variants.isNotEmpty) {
      return variants.any((v) => v.isActive && v.stock > 0);
    }
    return false;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawVariants = (json['variants'] as List<dynamic>?) ?? [];
    List<ProductVariantModel> parsedVariants =
        rawVariants.map((e) => ProductVariantModel.fromJson(e as Map<String, dynamic>)).toList();

    // Fallback if variants are flat or empty
    if (parsedVariants.isEmpty) {
      if (json['fromPrice'] != null || json['price'] != null) {
        final pr = (json['fromPrice'] ?? json['price'] ?? 350) as num;
        final compPr = json['comparePrice'] as num?;
        parsedVariants = [
          ProductVariantModel(
            id: json['variant_id'] ?? json['variantId'] ?? (json['id'] ?? 1),
            productId: json['id'] ?? 1,
            weight: json['weight'] ?? '500 g',
            price: compPr?.toDouble() ?? pr.toDouble(),
            discountedPrice: compPr != null ? pr.toDouble() : null,
            stock: 50,
            isDefault: true,
          ),
        ];
      }
    }

    final tagsStr = json['tags']?.toString();
    final isBestsellerVal = json['is_bestseller'] == 1 ||
        json['is_bestseller'] == true ||
        json['isBestseller'] == true ||
        json['is_featured'] == 1 ||
        json['is_featured'] == true ||
        json['isFeatured'] == true ||
        (tagsStr != null && (tagsStr.contains('bestseller') || tagsStr.contains('best_seller')));

    final statusStr = (json['status']?.toString() ?? '').toLowerCase().trim();
    final isArchived = json['is_archived'] == 1 ||
        json['is_archived'] == true ||
        json['is_archived'] == '1' ||
        json['is_archived'] == 'true' ||
        json['isArchived'] == 1 ||
        json['isArchived'] == true ||
        json['isArchived'] == 'true' ||
        statusStr == 'archived';

    final isExplicitlyInactive = json['is_active'] == 0 ||
        json['is_active'] == false ||
        json['is_active'] == '0' ||
        json['is_active'] == 'false' ||
        json['isActive'] == 0 ||
        json['isActive'] == false ||
        json['isActive'] == '0' ||
        json['isActive'] == 'false' ||
        statusStr == 'inactive';

    final isActiveVal = !isArchived && !isExplicitlyInactive;

    final rawReviews = (json['reviews'] as List<dynamic>?) ?? [];
    final parsedReviews = rawReviews
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return ProductModel(
      id: json['id'] ?? 0,
      categoryId: json['category_id'] ?? json['categoryId'],
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'],
      badge: json['badge'],
      rawImageUrl: json['image_url'] ?? json['imageUrl'] ?? '',
      tags: tagsStr,
      isBestseller: isBestsellerVal,
      isSpecial: json['is_special'] == 1 || json['is_special'] == true || json['isSpecial'] == true,
      isActive: isActiveVal,
      categoryName: json['category_name'] ?? json['categoryName'],
      categorySlug: json['category_slug'] ?? json['categorySlug'],
      fromPrice: (json['fromPrice'] as num?)?.toDouble() ?? (json['from_price'] as num?)?.toDouble(),
      comparePrice: (json['comparePrice'] as num?)?.toDouble() ?? (json['compare_price'] as num?)?.toDouble(),
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? (json['avg_rating'] as num?)?.toDouble() ?? 0.0,
      wishlistCount: (json['wishlistCount'] as num?)?.toInt() ?? (json['wishlist_count'] as num?)?.toInt() ?? 0,
      reviews: parsedReviews,
      variants: parsedVariants,
    );
  }
}
