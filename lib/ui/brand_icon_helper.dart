import 'package:flutter/material.dart';

class BrandIconHelper {
  // Define colors for the fallback avatars
  static const List<Color> _avatarColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal
  ];

  static Widget buildIcon(String issuer, double size) {
    final String cleanIssuer = issuer.trim().toLowerCase();

    // 1. Check for specific brands and return their assets
    // You must add these PNGs to assets/brands/ folder later!
    if (cleanIssuer.contains('google')) {
      return _buildAssetIcon('assets/brands/google.png', size);
    } else if (cleanIssuer.contains('facebook')) {
      return _buildAssetIcon('assets/brands/facebook.png', size);
    } else if (cleanIssuer.contains('github')) {
      return _buildAssetIcon('assets/brands/github.png', size);
    } else if (cleanIssuer.contains('amazon')) {
      return _buildAssetIcon('assets/brands/amazon.png', size);
    } else if (cleanIssuer.contains('microsoft')) {
      return _buildAssetIcon('assets/brands/microsoft.png', size);
    }

    // 2. Fallback: Letter Avatar (Phase 6 Requirement)
    return _buildLetterAvatar(issuer, size);
  }

  static Widget _buildAssetIcon(String path, double size) {
    return Image.asset(
      path,
      width: size,
      height: size,
      errorBuilder: (ctx, err, stack) =>
          _buildLetterAvatar("?", size), // Safety fallback
    );
  }

  static Widget _buildLetterAvatar(String name, double size) {
    final String letter = name.isNotEmpty ? name[0].toUpperCase() : "?";
    final int colorIndex = name.hashCode.abs() % _avatarColors.length;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _avatarColors[colorIndex],
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
