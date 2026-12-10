import '../utils/constants.dart';

class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? rawImageUrl;
  final int displayOrder;
  final int productCount;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.rawImageUrl,
    required this.displayOrder,
    this.productCount = 0,
  });

  String get imageUrl => AppConstants.resolveImageUrl(rawImageUrl);

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      rawImageUrl: json['image_url'] ?? json['imageUrl'],
      displayOrder: json['sort_order'] ?? json['sortOrder'] ?? json['display_order'] ?? 0,
      productCount: json['product_count'] ?? json['productCount'] ?? 0,
    );
  }
}
