class BannerModel {
  final int id;
  final String title;
  final String? subtitle;
  final String? badge;
  final String imageUrl;
  final String? actionType;
  final String? actionValue;
  final int displayOrder;
  final bool isActive;

  BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.badge,
    required this.imageUrl,
    this.actionType,
    this.actionValue,
    required this.displayOrder,
    required this.isActive,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      subtitle: json['subtitle'],
      badge: json['badge'],
      imageUrl: json['image_url'] ?? '',
      actionType: json['action_type'],
      actionValue: json['action_value'],
      displayOrder: json['display_order'] ?? 0,
      isActive: json['is_active'] == 1 || json['is_active'] == true,
    );
  }
}
