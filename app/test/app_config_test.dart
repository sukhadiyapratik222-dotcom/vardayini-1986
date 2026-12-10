import 'package:flutter_test/flutter_test.dart';
import 'package:app/core/app_config.dart';
import 'package:app/utils/constants.dart';

void main() {
  group('AppConfig & AppConstants Unit Tests', () {
    test('apiBaseUrl ends with trailing slash for RFC 3986 relative endpoint resolution', () {
      expect(AppConfig.apiBaseUrl.endsWith('/'), isTrue);
      expect(AppConfig.apiBaseUrl, contains('/api/'));
    });

    test('serverHost does not contain trailing slash or /api segment', () {
      expect(AppConfig.serverHost.endsWith('/'), isFalse);
      expect(AppConfig.serverHost.endsWith('/api'), isFalse);
    });

    test('AppConstants delegates baseUrl and serverHost to AppConfig', () {
      expect(AppConstants.baseUrl, equals(AppConfig.apiBaseUrl));
      expect(AppConstants.serverHost, equals(AppConfig.serverHost));
    });

    test('resolveImageUrl converts relative paths to absolute URLs using serverHost', () {
      const relative = '/uploads/12345-kaju.jpg';
      final resolved = AppConfig.resolveImageUrl(relative);
      expect(resolved, startsWith(AppConfig.serverHost));
      expect(resolved, endsWith(relative));
    });

    test('resolveImageUrl preserves external HTTP/HTTPS URLs', () {
      const external = 'https://images.unsplash.com/photo-1599785209707?w=500';
      final resolved = AppConfig.resolveImageUrl(external);
      expect(resolved, equals(external));
    });

    test('resolveImageUrl preserves local Flutter asset paths', () {
      expect(AppConfig.resolveImageUrl('assets/images/kaju-katli.jpg'), equals('assets/images/kaju-katli.jpg'));
      expect(AppConfig.resolveImageUrl('/assets/images/kaju-katli.jpg'), equals('assets/images/kaju-katli.jpg'));
      expect(AppConfig.resolveImageUrl('assets/assets/images/kaju-katli.jpg'), equals('assets/images/kaju-katli.jpg'));
    });

    test('resolveImageUrl returns fallback image for null and empty inputs', () {
      final nullResolved = AppConfig.resolveImageUrl(null);
      final emptyResolved = AppConfig.resolveImageUrl('   ');
      expect(nullResolved, startsWith('https://images.unsplash.com'));
      expect(emptyResolved, startsWith('https://images.unsplash.com'));
    });

    test('AppConstants brand values and thresholds are configured correctly', () {
      expect(AppConstants.freeDeliveryAmount, equals(799.0));
      expect(AppConstants.standardDeliveryFee, equals(49.0));
      expect(AppConstants.upiVpa, equals('vardayinisweet@okaxis'));
      expect(AppConstants.upiPayeeName, equals('Vardayini Sweet Mart'));
    });
  });
}
