import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../utils/theme.dart';

class SweetImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final String fallbackAsset;

  const SweetImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallbackAsset = 'assets/images/kaju-katli.jpg',
  });

  String _cleanAssetPath(String path) {
    String clean = path.trim();
    while (clean.startsWith('assets/assets/')) {
      clean = clean.substring(7);
    }
    if (!clean.startsWith('assets/')) {
      clean = 'assets/$clean';
    }
    return clean;
  }

  @override
  Widget build(BuildContext context) {
    final rawUrl = imageUrl?.trim() ?? '';
    final safeFallback = _cleanAssetPath(fallbackAsset);

    Widget placeholderWidget() {
      return Container(
        width: width,
        height: height,
        color: AppTheme.royalBlueSoft,
        child: const Center(
          child: Text(
            'વ',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.saffronGold,
            ),
          ),
        ),
      );
    }

    Widget fallbackWidget() {
      return Image.asset(
        safeFallback,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, err, st) => placeholderWidget(),
      );
    }

    if (rawUrl.isEmpty) {
      return fallbackWidget();
    }

    // Normalize any duplicated 'assets/assets/'
    String cleanUrl = rawUrl;
    while (cleanUrl.startsWith('assets/assets/')) {
      cleanUrl = cleanUrl.substring(7);
    }

    // Explicit local asset
    if (cleanUrl.startsWith('assets/')) {
      return Image.asset(
        cleanUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, err, st) => fallbackWidget(),
      );
    }

    // Convert relative URLs (e.g. /uploads/...) or localhost URLs to full device-accessible URLs
    final resolvedUrl = AppConfig.resolveImageUrl(cleanUrl);

    if (resolvedUrl.startsWith('assets/')) {
      return Image.asset(
        resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, err, st) => fallbackWidget(),
      );
    }

    if (resolvedUrl.startsWith('http://') || resolvedUrl.startsWith('https://')) {
      return Image.network(
        resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: width != null && width!.isFinite ? (width! * 2).round() : 600,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppTheme.royalBlueSoft.withValues(alpha: 0.45),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.royalBlue),
              ),
            ),
          );
        },
        errorBuilder: (ctx, err, st) => fallbackWidget(),
      );
    }

    // Relative asset fallback
    return fallbackWidget();
  }
}
