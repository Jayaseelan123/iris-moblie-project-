import 'package:flutter/material.dart';

/// IRIS Official Brand Logo
/// Renders exclusively the official "iris SOFTWARE LABS" logo mark provided by the user.
/// No procedural building icons or duplicate text widgets.
class IrisBrandLogo extends StatelessWidget {
  final double size;
  final bool isDarkBackground;
  final bool showSubtitle;
  final bool isVertical;

  const IrisBrandLogo({
    super.key,
    this.size = 56,
    this.isDarkBackground = false,
    this.showSubtitle = false,
    this.isVertical = false,
  });

  @override
  Widget build(BuildContext context) {
    // Official iris SOFTWARE LABS logo asset
    final logoImage = Image.asset(
      'assets/images/iris_logo.png',
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/images/iris_software_labs_logo.png',
          height: size,
          fit: BoxFit.contain,
        );
      },
    );

    if (isDarkBackground) {
      // On dark backgrounds, wrap in a crisp white rounded container
      // so the charcoal/black lettering of the official logo is clearly visible
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: size * 0.22,
          vertical: size * 0.14,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: logoImage,
      );
    }

    return logoImage;
  }
}
