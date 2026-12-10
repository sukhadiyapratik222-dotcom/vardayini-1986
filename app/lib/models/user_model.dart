class UserModel {
  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? role;
  final String? address;
  final String city;
  final String pincode;
  final String? avatarUrl;
  final String? customerId;
  final String? memberSince;
  final int totalOrders;
  final int activeOrders;
  final int loyaltyPoints;
  final String tierName;
  final String tierBadge;
  final int savedAddressesCount;

  UserModel({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.role,
    this.address,
    this.city = 'Kalol',
    this.pincode = '382721',
    this.avatarUrl,
    this.customerId,
    this.memberSince,
    this.totalOrders = 0,
    this.activeOrders = 0,
    this.loyaltyPoints = 0,
    this.tierName = 'Royal Patron',
    this.tierBadge = '🌿 Member',
    this.savedAddressesCount = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Check if payload is wrapped in { "user": { ... } }
    final u = (json['user'] is Map<String, dynamic>) ? json['user'] as Map<String, dynamic> : json;

    final stats = u['stats'] as Map<String, dynamic>?;
    final rewards = u['rewards'] as Map<String, dynamic>?;

    final totalOrd = (stats?['totalOrders'] as num?)?.toInt() ??
        (u['totalOrders'] as num?)?.toInt() ??
        (u['total_orders'] as num?)?.toInt() ??
        0;

    final compOrd = (stats?['completedOrders'] as num?)?.toInt() ?? 0;
    final actOrd = (stats != null)
        ? (totalOrd - compOrd).clamp(0, totalOrd)
        : ((u['activeOrders'] as num?)?.toInt() ?? 0);

    final points = (rewards?['points'] as num?)?.toInt() ??
        (u['loyaltyPoints'] as num?)?.toInt() ??
        (u['loyalty_points'] as num?)?.toInt() ??
        0;

    final tName = rewards?['tier']?['name']?.toString() ??
        u['tierName']?.toString() ??
        'Royal Patron';

    final tBadge = rewards?['tier']?['badge']?.toString() ??
        u['tierBadge']?.toString() ??
        '🌿 Member';

    final addrCount = (stats?['savedAddressesCount'] as num?)?.toInt() ??
        (u['savedAddressesCount'] as num?)?.toInt() ??
        0;

    return UserModel(
      id: u['id'] ?? 0,
      name: u['name'] ?? '',
      phone: u['phone']?.toString(),
      email: u['email']?.toString(),
      role: u['role']?.toString() ?? 'customer',
      address: u['address']?.toString(),
      city: u['city']?.toString() ?? 'Kalol',
      pincode: u['pincode']?.toString() ?? '382721',
      avatarUrl: u['avatarUrl']?.toString() ?? u['avatar_url']?.toString(),
      customerId: u['customerId']?.toString() ?? u['customer_id']?.toString(),
      memberSince: u['memberSince']?.toString() ?? u['member_since']?.toString(),
      totalOrders: totalOrd,
      activeOrders: actOrd,
      loyaltyPoints: points,
      tierName: tName,
      tierBadge: tBadge,
      savedAddressesCount: addrCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'address': address,
      'city': city,
      'pincode': pincode,
      'avatarUrl': avatarUrl,
      'customerId': customerId,
      'memberSince': memberSince,
      'totalOrders': totalOrders,
      'activeOrders': activeOrders,
      'loyaltyPoints': loyaltyPoints,
      'tierName': tierName,
      'tierBadge': tierBadge,
      'savedAddressesCount': savedAddressesCount,
    };
  }

  UserModel copyWith({
    String? name,
    String? phone,
    String? email,
    String? role,
    String? address,
    String? city,
    String? pincode,
    String? avatarUrl,
    String? customerId,
    String? memberSince,
    int? totalOrders,
    int? activeOrders,
    int? loyaltyPoints,
    String? tierName,
    String? tierBadge,
    int? savedAddressesCount,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      address: address ?? this.address,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      customerId: customerId ?? this.customerId,
      memberSince: memberSince ?? this.memberSince,
      totalOrders: totalOrders ?? this.totalOrders,
      activeOrders: activeOrders ?? this.activeOrders,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      tierName: tierName ?? this.tierName,
      tierBadge: tierBadge ?? this.tierBadge,
      savedAddressesCount: savedAddressesCount ?? this.savedAddressesCount,
    );
  }
}
