import 'package:flutter/material.dart';
import '../utils/theme.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool isLight;
  final VoidCallback? onTap;

  const BrandLogo({
    super.key,
    this.size = 36,
    this.showText = false,
    this.isLight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Exact Gujarati royal crest from Vardayini website site-header.tsx:
    // Gold gradient border (#DFB755 to #B89130), royal blue background (#0B2F8A),
    // and the gold Gujarati letter 'વ'
    final crest = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFDFB755), Color(0xFFB89130)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: (isLight ? Colors.black : AppTheme.royalBlue).withValues(alpha: 0.18),
            blurRadius: size * 0.2,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.06),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0B2F8A),
          shape: BoxShape.circle,
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/images/brand-logo.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Center(
              child: Text(
                'વ',
                style: TextStyle(
                  fontSize: size * 0.52,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFDFB755),
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!showText) {
      return GestureDetector(onTap: onTap, child: crest);
    }

    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          crest,
          SizedBox(width: size * 0.25),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VARDAYINI',
                style: TextStyle(
                  fontSize: size * 0.44,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: isLight ? Colors.white : AppTheme.royalBlue,
                  height: 1.1,
                ),
              ),
              Text(
                'SWEET MART · ESTD 1951',
                style: TextStyle(
                  fontSize: (size * 0.22).clamp(8.0, 11.0),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.4,
                  color: isLight ? const Color(0xFFDFB755) : const Color(0xFFB89130),
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
