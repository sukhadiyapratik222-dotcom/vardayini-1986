import '../utils/constants.dart';
import 'product_model.dart';

class CartItemModel {
  final int id;
  final int variantId;
  final int productId;
  final String name;
  final String slug;
  final String rawImageUrl;
  final String weight;
  int quantity;
  final double price;
  final double? discountedPrice;
  final int stock;

  CartItemModel({
    required this.id,
    required this.variantId,
    required this.productId,
    required this.name,
    required this.slug,
    required this.rawImageUrl,
    required this.weight,
    required this.quantity,
    required this.price,
    this.discountedPrice,
    this.stock = 50,
  });

  String get imageUrl => AppConstants.resolveImageUrl(rawImageUrl);
  String get productName => name;

  double get unitPrice => (discountedPrice != null && discountedPrice! > 0) ? discountedPrice! : price;
  double get lineTotal => unitPrice * quantity;

  factory CartItemModel.fromLineJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: json['id'] ?? json['variant_id'] ?? json['variantId'] ?? 0,
      variantId: json['variant_id'] ?? json['variantId'] ?? 0,
      productId: json['product_id'] ?? json['productId'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      rawImageUrl: json['image_url'] ?? json['imageUrl'] ?? '',
      weight: json['weight'] ?? '500 g',
      quantity: json['quantity'] is int ? json['quantity'] : int.tryParse('${json['quantity']}') ?? 1,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      discountedPrice: (json['discounted_price'] as num?)?.toDouble() ??
          (json['discountedPrice'] as num?)?.toDouble(),
      stock: json['stock'] is int ? json['stock'] : 50,
    );
  }

  factory CartItemModel.fromProductVariant({
    required ProductModel product,
    required ProductVariantModel variant,
    int quantity = 1,
  }) {
    return CartItemModel(
      id: variant.id,
      variantId: variant.id,
      productId: product.id,
      name: product.name,
      slug: product.slug,
      rawImageUrl: product.rawImageUrl,
      weight: variant.weight,
      quantity: quantity,
      price: variant.price,
      discountedPrice: variant.discountedPrice,
      stock: variant.stock,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'variant_id': variantId,
      'product_id': productId,
      'name': name,
      'slug': slug,
      'weight': weight,
      'quantity': quantity,
      'price': price,
      'discounted_price': discountedPrice,
      'image_url': rawImageUrl,
    };
  }
}
