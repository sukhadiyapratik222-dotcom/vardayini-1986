import 'package:flutter/foundation.dart';

/// Central environment and network configuration for Vardayini Sweets.
///
/// Automatically selects the correct base URL depending on runtime platform:
/// - **Web (Chrome)**: `http://localhost:9449`
/// - **Android Emulator**: `http://10.0.2.2:9449`
/// - **Real Android Device**: Configurable LAN IP `http://192.168.x.x:9449`
///   (pass via `--dart-define=LAN_IP=192.168.1.x` or `--dart-define=REAL_DEVICE=true`)
/// - **Release / Production**: Uses `--dart-define=BASE_URL=https://your-domain.com`
///   (defaults to `https://vardayini.com`)
class AppConfig {
  AppConfig._();

  // --- Environment Variables (via --dart-define) ---
  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');
  static const String _envLanIp = String.fromEnvironment('LAN_IP');
  static const bool _envRealDevice = bool.fromEnvironment('REAL_DEVICE', defaultValue: false);
  static const int _envPort = int.fromEnvironment('PORT', defaultValue: 9449);

  /// Default production URL when not specified via --dart-define=BASE_URL
  static const String defaultProductionUrl = 'https://vardayini.com';

  /// Default fallback LAN IP for physical device testing when not passed via --dart-define=LAN_IP
  static const String defaultLanIp = '192.168.1.100';

  /// Active port for the backend server in debug mode
  static int get port => _envPort;

  /// Returns the base server host without the `/api` prefix (e.g. `http://10.0.2.2:9449` or `https://vardayini.com`)
  static String get serverHost {
    // 1. Explicit compile-time base URL override (takes top priority)
    if (_envBaseUrl.isNotEmpty) {
      String clean = _envBaseUrl.trim();
      while (clean.endsWith('/')) {
        clean = clean.substring(0, clean.length - 1);
      }
      if (clean.endsWith('/api')) {
        clean = clean.substring(0, clean.length - 4);
      }
      while (clean.endsWith('/')) {
        clean = clean.substring(0, clean.length - 1);
      }
      return clean;
    }

    // 2. Production release build
    if (kReleaseMode) {
      return defaultProductionUrl;
    }

    // 3. Flutter Web (Chrome / Browser)
    if (kIsWeb) {
      return 'http://localhost:$port';
    }

    // 4. Android platform
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Real Android device over Wi-Fi / LAN
      if (_envLanIp.isNotEmpty || _envRealDevice) {
        final ip = _envLanIp.isNotEmpty ? _envLanIp : defaultLanIp;
        return 'http://$ip:$port';
      }
      // Android Emulator standard loopback
      return 'http://10.0.2.2:$port';
    }

    // 5. Desktop (Windows / macOS / Linux) & iOS Simulator
    return 'http://localhost:$port';
  }

  /// Full API base endpoint with trailing slash (e.g. `http://10.0.2.2:9449/api/`).
  /// The trailing slash is required by RFC 3986 so Dio resolves relative endpoints without replacing `/api`.
  static String get apiBaseUrl => '$serverHost/api/';

  /// Converts any image URL (relative `/uploads/...`, localhost on emulator, or external CDN)
  /// into an absolute, accessible URL for mobile devices.
  static String resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      return 'https://images.unsplash.com/photo-1599785209707-a456fc1337bb?w=500&auto=format&fit=crop&q=80';
    }
    String clean = url.trim();

    // 1. Normalize duplicate assets/assets/ prefix
    while (clean.startsWith('assets/assets/')) {
      clean = clean.substring(7);
    }

    // 2. Local Flutter asset paths (e.g. `assets/images/...` or `/assets/images/...`)
    if (clean.startsWith('assets/')) {
      return clean;
    }
    if (clean.startsWith('/assets/')) {
      return clean.substring(1);
    }

    // 3. Absolute URLs
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      // If the backend sent a localhost URL in debug, rewrite to the active serverHost
      if (!kReleaseMode && clean.contains('localhost:$port')) {
        final hostWithoutScheme = serverHost.replaceFirst(RegExp(r'^https?://'), '');
        return clean.replaceAll('localhost:$port', hostWithoutScheme);
      }
      return clean;
    }

    // 4. Relative paths from backend (e.g. `/uploads/...` or `/images/...`)
    if (clean.startsWith('/')) {
      return '$serverHost$clean';
    }
    return '$serverHost/$clean';
  }
}
