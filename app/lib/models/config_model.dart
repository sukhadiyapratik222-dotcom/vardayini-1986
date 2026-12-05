import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'banner_model.dart';

Color parseHexColor(String? hexString, Color fallback) {
  if (hexString == null || hexString.trim().isEmpty) return fallback;
  try {
    String hex = hexString.replaceAll('#', '').trim();
    if (hex.length == 6) hex = 'FF$hex';
    final val = int.tryParse(hex, radix: 16);
    return val != null ? Color(val) : fallback;
  } catch (_) {
    return fallback;
  }
}

class MobileThemeConfig {
  final String primaryColor;
  final String accentColor;
  final String bgColor;

  MobileThemeConfig({
    required this.primaryColor,
    required this.accentColor,
    required this.bgColor,
  });

  Color get primaryColorValue => parseHexColor(primaryColor, const Color(0xFF0B1B4F));
  Color get accentColorValue => parseHexColor(accentColor, const Color(0xFFDFB755));
  Color get bgColorValue => parseHexColor(bgColor, const Color(0xFFFDFBF7));

  factory MobileThemeConfig.fromMap(Map<String, dynamic>? map) {
    return MobileThemeConfig(
      primaryColor: map?['primaryColor']?.toString() ?? map?['primary_color']?.toString() ?? '#0B1B4F',
      accentColor: map?['accentColor']?.toString() ?? map?['accent_color']?.toString() ?? '#DFB755',
      bgColor: map?['bgColor']?.toString() ?? map?['background_color']?.toString() ?? '#FDFBF7',
    );
  }
}

class MobileAnnouncementConfig {
  final bool enabled;
  final String text;
  final String couponCode;

  MobileAnnouncementConfig({
    this.enabled = true,
    this.text = '',
    this.couponCode = '',
  });

  factory MobileAnnouncementConfig.fromMap(Map<String, dynamic>? map) {
    return MobileAnnouncementConfig(
      enabled: map?['enabled'] != false,
      text: map?['text']?.toString() ?? '',
      couponCode: map?['couponCode']?.toString() ?? '',
    );
  }
}

class MobileHeroConfig {
  final bool enabled;
  final String badge;
  final String tag;
  final String title;
  final String description;
  final String priceText;
  final String weightText;
  final String buttonText;
  final String buttonLink;
  final String imageUrl;

  MobileHeroConfig({
    this.enabled = true,
    this.badge = '100% Shuddh Desi Ghee',
    this.tag = 'New Artisanal Creation',
    this.title = 'Dubai Chocolate Ladoo',
    this.description = 'A decadent fusion of traditional besan and rich Belgian pistachio knafeh chocolate.',
    this.priceText = '₹499',
    this.weightText = '/ 250g',
    this.buttonText = 'Order Now',
    this.buttonLink = '/shop/dubai-chocolate-ladoo',
    this.imageUrl = '',
  });

  factory MobileHeroConfig.fromMap(Map<String, dynamic>? map) {
    return MobileHeroConfig(
      enabled: map?['enabled'] != false,
      badge: map?['badge']?.toString() ?? '100% Shuddh Desi Ghee',
      tag: map?['tag']?.toString() ?? 'New Artisanal Creation',
      title: map?['title']?.toString() ?? '',
      description: map?['description']?.toString() ?? '',
      priceText: map?['priceText']?.toString() ?? '',
      weightText: map?['weightText']?.toString() ?? '',
      buttonText: map?['buttonText']?.toString() ?? 'Order Now',
      buttonLink: map?['buttonLink']?.toString() ?? '',
      imageUrl: AppConstants.resolveImageUrl(map?['imageUrl']?.toString()),
    );
  }
}

class MobileMarqueeConfig {
  final bool enabled;
  final List<String> items;

  MobileMarqueeConfig({
    this.enabled = true,
    this.items = const [],
  });

  factory MobileMarqueeConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['items'] as List<dynamic>?;
    return MobileMarqueeConfig(
      enabled: map?['enabled'] != false,
      items: list?.map((e) => e.toString()).toList() ?? [
        'Kaju Katli',
        'Shahi Gulab Jamun',
        'Kesar Peda',
        'Mohanthal',
        'Motichoor Ladoo',
        'Kaju Pista Roll',
      ],
    );
  }
}

class MobileCategoryItem {
  final String id;
  final String name;
  final String slug;
  final String imageUrl;
  final bool active;

  MobileCategoryItem({
    required this.id,
    required this.name,
    required this.slug,
    required this.imageUrl,
    this.active = true,
  });

  factory MobileCategoryItem.fromMap(Map<String, dynamic> map) {
    return MobileCategoryItem(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      slug: map['slug']?.toString() ?? '',
      imageUrl: AppConstants.resolveImageUrl(map['imageUrl']?.toString()),
      active: map['active'] != false,
    );
  }
}

class MobileCategoriesConfig {
  final bool enabled;
  final String title;
  final String viewAllText;
  final String viewAllUrl;
  final List<MobileCategoryItem> items;

  MobileCategoriesConfig({
    this.enabled = true,
    this.title = 'Shop By Category',
    this.viewAllText = 'View All',
    this.viewAllUrl = '/shop',
    this.items = const [],
  });

  factory MobileCategoriesConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['items'] as List<dynamic>?;
    return MobileCategoriesConfig(
      enabled: map?['enabled'] != false,
      title: map?['title']?.toString() ?? 'Shop By Category',
      viewAllText: map?['viewAllText']?.toString() ?? 'View All',
      viewAllUrl: map?['viewAllUrl']?.toString() ?? '/shop',
      items: list
              ?.map((e) => MobileCategoryItem.fromMap(e as Map<String, dynamic>))
              .where((c) => c.active)
              .toList() ??
          [],
    );
  }
}

class MobileBestsellerItem {
  final String id;
  final String name;
  final String sublabel;
  final String badge;
  final double price;
  final String weight;
  final String imageUrl;
  final String slug;
  final int? productId;
  final int? variantId;

  MobileBestsellerItem({
    required this.id,
    required this.name,
    this.sublabel = '',
    this.badge = '',
    required this.price,
    this.weight = '',
    required this.imageUrl,
    this.slug = '',
    this.productId,
    this.variantId,
  });

  factory MobileBestsellerItem.fromMap(Map<String, dynamic> map) {
    return MobileBestsellerItem(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      sublabel: map['sublabel']?.toString() ?? '',
      badge: map['badge']?.toString() ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      weight: map['weight']?.toString() ?? '',
      imageUrl: AppConstants.resolveImageUrl(map['imageUrl']?.toString()),
      slug: map['slug']?.toString() ?? '',
      productId: map['productId'] is int ? map['productId'] : int.tryParse('${map['productId']}'),
      variantId: map['variantId'] is int ? map['variantId'] : int.tryParse('${map['variantId']}'),
    );
  }
}

class MobileBestsellersConfig {
  final bool enabled;
  final String tag;
  final String title;
  final String viewAllText;
  final String viewAllUrl;
  final List<MobileBestsellerItem> items;

  MobileBestsellersConfig({
    this.enabled = true,
    this.tag = 'Handcrafted Daily',
    this.title = 'Signature Best Sellers',
    this.viewAllText = 'See All',
    this.viewAllUrl = '/shop',
    this.items = const [],
  });

  factory MobileBestsellersConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['items'] as List<dynamic>?;
    return MobileBestsellersConfig(
      enabled: map?['enabled'] != false,
      tag: map?['tag']?.toString() ?? 'Handcrafted Daily',
      title: map?['title']?.toString() ?? 'Signature Best Sellers',
      viewAllText: map?['viewAllText']?.toString() ?? 'See All',
      viewAllUrl: map?['viewAllUrl']?.toString() ?? '/shop',
      items: list?.map((e) => MobileBestsellerItem.fromMap(e as Map<String, dynamic>)).toList() ?? [],
    );
  }
}

class MobileJourneyStatItem {
  final String value;
  final String label;

  MobileJourneyStatItem({required this.value, required this.label});

  factory MobileJourneyStatItem.fromMap(Map<String, dynamic> map) {
    return MobileJourneyStatItem(
      value: map['value']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
    );
  }
}

class MobileJourneyStatsConfig {
  final bool enabled;
  final String tag;
  final String title;
  final String description;
  final List<MobileJourneyStatItem> stats;

  MobileJourneyStatsConfig({
    this.enabled = true,
    this.tag = 'A Legacy of Trust',
    this.title = 'A Journey Of 75 Years',
    this.description = '',
    this.stats = const [],
  });

  factory MobileJourneyStatsConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['stats'] as List<dynamic>?;
    return MobileJourneyStatsConfig(
      enabled: map?['enabled'] != false,
      tag: map?['tag']?.toString() ?? 'A Legacy of Trust',
      title: map?['title']?.toString() ?? 'A Journey Of 75 Years',
      description: map?['description']?.toString() ??
          'Serving generations with uncompromised quality, authentic halwai recipes, and 100% Shuddh Desi Ghee in Kalol since 1951.',
      stats: list?.map((e) => MobileJourneyStatItem.fromMap(e as Map<String, dynamic>)).toList() ?? [
        MobileJourneyStatItem(value: '75+', label: 'Years Legacy'),
        MobileJourneyStatItem(value: '150+', label: 'Delicacies'),
        MobileJourneyStatItem(value: '2M+', label: 'Happy Patrons'),
      ],
    );
  }
}

class MobileTasteQuizConfig {
  final bool enabled;
  final String tag;
  final String title;
  final String description;
  final String buttonText;
  final String buttonLink;

  MobileTasteQuizConfig({
    this.enabled = true,
    this.tag = 'Mithai Quiz',
    this.title = 'Quick Taste Match Finder',
    this.description = 'Confused about what to pick? Take our quick taste finder to discover your ideal sweet match!',
    this.buttonText = 'Start Quiz',
    this.buttonLink = '/find-your-sweet',
  });

  factory MobileTasteQuizConfig.fromMap(Map<String, dynamic>? map) {
    return MobileTasteQuizConfig(
      enabled: map?['enabled'] != false,
      tag: map?['tag']?.toString() ?? 'Mithai Quiz',
      title: map?['title']?.toString() ?? 'Quick Taste Match Finder',
      description: map?['description']?.toString() ??
          'Confused about what to pick? Take our quick taste finder to discover your ideal sweet match!',
      buttonText: map?['buttonText']?.toString() ?? 'Start Quiz',
      buttonLink: map?['buttonLink']?.toString() ?? '/find-your-sweet',
    );
  }
}

class MobileStoreItem {
  final String name;
  final String address;
  final String timings;

  MobileStoreItem({required this.name, required this.address, required this.timings});

  factory MobileStoreItem.fromMap(Map<String, dynamic> map) {
    return MobileStoreItem(
      name: map['name']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      timings: map['timings']?.toString() ?? '',
    );
  }
}

class MobileOutletsConfig {
  final bool enabled;
  final String tag;
  final String title;
  final List<MobileStoreItem> stores;

  MobileOutletsConfig({
    this.enabled = true,
    this.tag = 'Visit Us',
    this.title = 'Our Flagship Stores',
    this.stores = const [],
  });

  factory MobileOutletsConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['stores'] as List<dynamic>?;
    return MobileOutletsConfig(
      enabled: map?['enabled'] != false,
      tag: map?['tag']?.toString() ?? 'Visit Us',
      title: map?['title']?.toString() ?? 'Our Flagship Stores',
      stores: list?.map((e) => MobileStoreItem.fromMap(e as Map<String, dynamic>)).toList() ?? [
        MobileStoreItem(
          name: 'Vardayini Main Bazaar Counter',
          address: '6A, Navjivan Shopping Center, Kalol 382721',
          timings: 'Open 8:00 AM - 10:00 PM',
        ),
        MobileStoreItem(
          name: 'Vardayini Satellite Outlet',
          address: 'Station Road, Navjivan Corner, Kalol 382721',
          timings: 'Open 9:00 AM - 10:30 PM',
        ),
      ],
    );
  }
}

class MobileBottomNavTab {
  final String id;
  final String label;
  final String href;
  final String icon;
  final bool active;

  MobileBottomNavTab({
    required this.id,
    required this.label,
    required this.href,
    required this.icon,
    this.active = true,
  });

  factory MobileBottomNavTab.fromMap(Map<String, dynamic> map) {
    return MobileBottomNavTab(
      id: map['id']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      href: map['href']?.toString() ?? '',
      icon: map['icon']?.toString() ?? '',
      active: map['active'] != false,
    );
  }
}

class MobileBottomNavConfig {
  final bool enabled;
  final List<MobileBottomNavTab> tabs;

  MobileBottomNavConfig({
    this.enabled = true,
    this.tabs = const [],
  });

  factory MobileBottomNavConfig.fromMap(Map<String, dynamic>? map) {
    final list = map?['tabs'] as List<dynamic>?;
    return MobileBottomNavConfig(
      enabled: map?['enabled'] != false,
      tabs: list
              ?.map((e) => MobileBottomNavTab.fromMap(e as Map<String, dynamic>))
              .where((t) => t.active)
              .toList() ??
          [],
    );
  }
}

class MobileManagementConfig {
  final bool enabled;
  final String activeDesignId;
  final MobileThemeConfig theme;
  final MobileAnnouncementConfig announcement;
  final MobileHeroConfig hero;
  final MobileMarqueeConfig marquee;
  final MobileCategoriesConfig categories;
  final MobileBestsellersConfig bestsellers;
  final MobileJourneyStatsConfig journeyStats;
  final MobileTasteQuizConfig tasteQuizBanner;
  final MobileOutletsConfig outletsSection;
  final MobileBottomNavConfig bottomNav;

  MobileManagementConfig({
    required this.enabled,
    required this.activeDesignId,
    required this.theme,
    required this.announcement,
    required this.hero,
    required this.marquee,
    required this.categories,
    required this.bestsellers,
    required this.journeyStats,
    required this.tasteQuizBanner,
    required this.outletsSection,
    required this.bottomNav,
  });

  factory MobileManagementConfig.fromMap(Map<String, dynamic>? map) {
    final isEnabled = map?['enabled'] != false;
    return MobileManagementConfig(
      enabled: isEnabled,
      activeDesignId: map?['activeDesignId']?.toString() ?? 'artisanal-modern',
      theme: MobileThemeConfig.fromMap(map?['theme'] as Map<String, dynamic>?),
      announcement: MobileAnnouncementConfig.fromMap(map?['announcement'] as Map<String, dynamic>?),
      hero: MobileHeroConfig.fromMap(map?['hero'] as Map<String, dynamic>?),
      marquee: MobileMarqueeConfig.fromMap(map?['marquee'] as Map<String, dynamic>?),
      categories: MobileCategoriesConfig.fromMap(map?['categories'] as Map<String, dynamic>?),
      bestsellers: MobileBestsellersConfig.fromMap(map?['bestsellers'] as Map<String, dynamic>?),
      journeyStats: MobileJourneyStatsConfig.fromMap(map?['journeyStats'] as Map<String, dynamic>?),
      tasteQuizBanner: MobileTasteQuizConfig.fromMap(map?['tasteQuizBanner'] as Map<String, dynamic>?),
      outletsSection: MobileOutletsConfig.fromMap(map?['outletsSection'] as Map<String, dynamic>?),
      bottomNav: MobileBottomNavConfig.fromMap(map?['bottomNav'] as Map<String, dynamic>?),
    );
  }

  factory MobileManagementConfig.defaults() {
    return MobileManagementConfig(
      enabled: true,
      activeDesignId: 'artisanal-modern',
      theme: MobileThemeConfig(
        primaryColor: '#0B1B4F',
        accentColor: '#DFB755',
        bgColor: '#FDFBF7',
      ),
      announcement: MobileAnnouncementConfig(
        enabled: true,
        text: 'Free delivery on orders above ₹799 • Use code FESTIVE15 for 15% off',
        couponCode: 'FESTIVE15',
      ),
      hero: MobileHeroConfig(),
      marquee: MobileMarqueeConfig.fromMap(null),
      categories: MobileCategoriesConfig.fromMap(null),
      bestsellers: MobileBestsellersConfig.fromMap(null),
      journeyStats: MobileJourneyStatsConfig.fromMap(null),
      tasteQuizBanner: MobileTasteQuizConfig.fromMap(null),
      outletsSection: MobileOutletsConfig.fromMap(null),
      bottomNav: MobileBottomNavConfig.fromMap(null),
    );
  }
}

class HomepageCustomSectionModel {
  final String id;
  final String label;
  final bool enabled;
  final String layoutVariant;
  final String badge;
  final String title;
  final String subtitle;
  final String buttonText;
  final String buttonUrl;
  final String imageUrl;
  final String bgStyle;
  final String textColor;
  final String position;
  final String startAt;
  final String endAt;

  HomepageCustomSectionModel({
    required this.id,
    required this.label,
    required this.enabled,
    this.layoutVariant = 'text_only',
    this.badge = '',
    this.title = '',
    this.subtitle = '',
    this.buttonText = '',
    this.buttonUrl = '',
    this.imageUrl = '',
    this.bgStyle = 'cream',
    this.textColor = 'dark',
    this.position = 'after_hero',
    this.startAt = '',
    this.endAt = '',
  });

  bool get isCurrentlyScheduled {
    final now = DateTime.now();
    if (startAt.isNotEmpty) {
      final s = DateTime.tryParse(startAt);
      if (s != null && now.isBefore(s)) return false;
    }
    if (endAt.isNotEmpty) {
      final e = DateTime.tryParse(endAt);
      if (e != null && now.isAfter(e)) return false;
    }
    return true;
  }

  factory HomepageCustomSectionModel.fromMap(Map<String, dynamic> map) {
    final content = map['content'] as Map<String, dynamic>? ?? {};
    return HomepageCustomSectionModel(
      id: map['id']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      enabled: map['enabled'] != false,
      layoutVariant: map['layoutVariant']?.toString() ?? 'text_only',
      badge: content['badge']?.toString() ?? '',
      title: content['title']?.toString() ?? map['label']?.toString() ?? '',
      subtitle: content['subtitle']?.toString() ?? '',
      buttonText: content['buttonText']?.toString() ?? '',
      buttonUrl: content['buttonUrl']?.toString() ?? '',
      imageUrl: content['imageUrl']?.toString() ?? '',
      bgStyle: content['bgStyle']?.toString() ?? 'cream',
      textColor: content['textColor']?.toString() ?? 'dark',
      position: content['position']?.toString() ?? 'after_hero',
      startAt: content['startAt']?.toString() ?? '',
      endAt: content['endAt']?.toString() ?? '',
    );
  }
}

class MobileConfigModel {
  final String appName;
  final String primaryColor;
  final String accentColor;
  final String backgroundColor;
  final String logoUrl;
  final bool maintenanceEnabled;
  final String maintenanceMessage;
  final bool announcementEnabled;
  final String announcementText;
  final String announcementCode;
  final double freeDeliveryThreshold;
  final List<BannerModel> banners;
  final List<String> sectionsOrder;
  final MobileManagementConfig mobileManagement;
  final List<HomepageCustomSectionModel> customHomepageSections;

  MobileConfigModel({
    required this.appName,
    required this.primaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.logoUrl,
    required this.maintenanceEnabled,
    required this.maintenanceMessage,
    required this.announcementEnabled,
    required this.announcementText,
    required this.announcementCode,
    this.freeDeliveryThreshold = 799.0,
    this.banners = const [],
    required this.sectionsOrder,
    required this.mobileManagement,
    this.customHomepageSections = const [],
  });

  Color get primaryColorValue => parseHexColor(primaryColor, const Color(0xFF0B1B4F));
  Color get accentColorValue => parseHexColor(accentColor, const Color(0xFFDFB755));
  Color get backgroundColorValue => parseHexColor(backgroundColor, const Color(0xFFFDFBF7));

  factory MobileConfigModel.fromJson(Map<String, dynamic> json) {
    final rawMobileMgmt = json['mobileManagement'] as Map<String, dynamic>?;
    final mobileMgmt = MobileManagementConfig.fromMap(rawMobileMgmt);

    final theme = (rawMobileMgmt?['theme'] as Map<String, dynamic>?) ?? (json['theme'] as Map<String, dynamic>?) ?? {};
    final announcement = (rawMobileMgmt?['announcement'] as Map<String, dynamic>?) ??
        (json['announcement'] as Map<String, dynamic>?) ??
        (json['announcements'] as Map<String, dynamic>?) ??
        {};
    final promotions = (json['promotions'] as Map<String, dynamic>?) ?? {};

    // Parse banners from heroPhotos or mobileManagement
    List<BannerModel> parsedBanners = [];
    final heroPhotos = (json['heroPhotos'] as List<dynamic>?) ?? [];
    if (heroPhotos.isNotEmpty) {
      parsedBanners = heroPhotos.where((h) => h['active'] != false).map((h) {
        return BannerModel(
          id: int.tryParse('${h['id']}') ?? 0,
          title: h['name']?.toString() ?? 'Special Handcrafted Sweets',
          subtitle: 'Pure Desi Ghee & Fresh Mawa',
          imageUrl: AppConstants.resolveImageUrl(h['image']?.toString()),
          displayOrder: h['order'] is int ? h['order'] : 0,
          isActive: h['active'] != false,
        );
      }).toList();
    }

    if (parsedBanners.isEmpty) {
      parsedBanners = [
        BannerModel(
          id: 1,
          title: 'Royal Handcrafted Mithai',
          subtitle: 'Pure Desi Cow Ghee • Since 1951',
          imageUrl: AppConstants.resolveImageUrl('/images/showcase/mysore-pak-clean.jpg'),
          displayOrder: 1,
          isActive: true,
        ),
        BannerModel(
          id: 2,
          title: 'Special Gujarati Farsan',
          subtitle: 'Fresh Daily Batch from Kalol Bhati Desk',
          imageUrl: AppConstants.resolveImageUrl('/images/kaju-katli.jpg'),
          displayOrder: 2,
          isActive: true,
        ),
      ];
    }

    final freeDeliveryVal = (promotions['freeDeliveryThreshold'] as num?)?.toDouble() ?? 799.0;
    final promoCode = promotions['couponCode']?.toString() ??
        announcement['couponCode']?.toString() ??
        mobileMgmt.announcement.couponCode;
    final annText = announcement['text']?.toString() ??
        (mobileMgmt.announcement.text.isNotEmpty
            ? mobileMgmt.announcement.text
            : 'Free delivery on orders above ₹${freeDeliveryVal.toInt()} • Code: $promoCode');

    final studioPub = json['homepageStudio']?['published'] as Map<String, dynamic>?;
    final activeTpl = studioPub?['activeTemplate']?.toString() ?? 'warm-cream';
    final tplSections = (studioPub?['templates']?[activeTpl]?['sections'] as List<dynamic>?) ?? [];
    final parsedCustomSections = tplSections
        .whereType<Map<String, dynamic>>()
        .where((s) => s['isCustom'] == true && s['enabled'] != false)
        .map((s) => HomepageCustomSectionModel.fromMap(s))
        .where((s) => s.isCurrentlyScheduled)
        .toList();

    return MobileConfigModel(
      appName: json['storeInfo']?['name']?.toString() ?? 'Vardayini Sweets',
      primaryColor: theme['primaryColor']?.toString() ?? theme['primary_color']?.toString() ?? mobileMgmt.theme.primaryColor,
      accentColor: theme['accentColor']?.toString() ?? theme['accent_color']?.toString() ?? mobileMgmt.theme.accentColor,
      backgroundColor: theme['bgColor']?.toString() ?? theme['background_color']?.toString() ?? mobileMgmt.theme.bgColor,
      logoUrl: json['logo']?['imageUrl']?.toString() ?? '',
      maintenanceEnabled: json['maintenance']?['enabled'] == true,
      maintenanceMessage: json['maintenance']?['message']?.toString() ??
          'Our kitchen is currently undergoing scheduled morning preparation.',
      announcementEnabled: announcement['enabled'] != false,
      announcementText: annText,
      announcementCode: promoCode,
      freeDeliveryThreshold: freeDeliveryVal,
      banners: parsedBanners,
      sectionsOrder: (json['sections_order'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          ['banners', 'categories', 'bestsellers', 'special_items', 'legacy_story', 'outlets'],
      mobileManagement: mobileMgmt,
      customHomepageSections: parsedCustomSections,
    );
  }

  factory MobileConfigModel.defaults() {
    final defaultMobileMgmt = MobileManagementConfig.defaults();
    return MobileConfigModel(
      appName: 'Vardayini Sweets',
      primaryColor: '#0B1B4F',
      accentColor: '#DFB755',
      backgroundColor: '#FDFBF7',
      logoUrl: '',
      maintenanceEnabled: false,
      maintenanceMessage: 'Our kitchen is currently undergoing scheduled morning preparation.',
      announcementEnabled: true,
      announcementText: 'Free delivery on orders above ₹799 • Use code FESTIVE15 for 15% off',
      announcementCode: 'FESTIVE15',
      freeDeliveryThreshold: 799.0,
      banners: [
        BannerModel(
          id: 1,
          title: 'Royal Handcrafted Mithai',
          subtitle: 'Pure Desi Cow Ghee • Since 1951',
          imageUrl: AppConstants.resolveImageUrl('/images/showcase/mysore-pak-clean.jpg'),
          displayOrder: 1,
          isActive: true,
        ),
      ],
      sectionsOrder: ['banners', 'categories', 'bestsellers', 'special_items', 'legacy_story', 'outlets'],
      mobileManagement: defaultMobileMgmt,
    );
  }
}
