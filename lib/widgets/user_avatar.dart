import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// Avatar inisial pengguna atau kelompok dengan warna deterministik berdasarkan ID/nama.
class UserAvatar extends StatelessWidget {
  final String name;
  final String? seedId;
  final double size;
  final bool isSquare;
  final IconData? iconOverride;

  const UserAvatar({
    super.key,
    required this.name,
    this.seedId,
    this.size = 42,
    this.isSquare = false,
    this.iconOverride,
  });

  Color get _bgColor {
    final key = (seedId ?? name).hashCode.abs();
    return AppColors.avatarPalette[key % AppColors.avatarPalette.length];
  }

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = _bgColor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(isSquare ? 12 : size / 2),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: iconOverride != null
          ? Icon(iconOverride, color: color, size: size * 0.5)
          : Text(
              _initials,
              style: TextStyle(
                color: color,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}

