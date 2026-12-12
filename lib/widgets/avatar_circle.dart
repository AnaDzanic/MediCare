import 'package:flutter/material.dart';

import '../consts/app_colors.dart';

class AvatarCircle extends StatelessWidget {
  final String name;
  final double size;
  final String? imageAsset;

  const AvatarCircle({
    super.key,
    required this.name,
    this.size = 48,
    this.imageAsset,
  });

  String _initials() {
    final parts = name
        .split(' ')
        .where((p) => p.isNotEmpty && p != 'Dr' && p != 'dr')
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0];
    return parts[0][0] + parts[parts.length - 1][0];
  }

  @override
  Widget build(BuildContext context) {
    final path = imageAsset?.trim() ?? '';
    if (path.isNotEmpty) {
      return ClipOval(
        child: Image.asset(
          path,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _initialAvatar(),
        ),
      );
    }

    return _initialAvatar();
  }

  Widget _initialAvatar() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
