import '../core/app_config.dart';

class AppConstants {
  // Base server host and API endpoint dynamically managed by AppConfig
  static String get serverHost => AppConfig.serverHost;
  static String get baseUrl => AppConfig.apiBaseUrl;

  // Resolves image paths (relative, uploads, external, or emulator/device host)
  static String resolveImageUrl(String? url) => AppConfig.resolveImageUrl(url);

  static const String appName = 'Vardayini Sweets';
  static const String storeTagline = 'Handcrafted Gujarati Mithai & Farsan Since 1951';
  static const double freeDeliveryAmount = 799.0;
  static const double standardDeliveryFee = 49.0;
  static const String upiVpa = 'vardayinisweet@okaxis';
  static const String upiPayeeName = 'Vardayini Sweet Mart';
}
