import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class GroupMemberAvatar extends StatelessWidget {
  const GroupMemberAvatar({
    super.key,
    required this.fullName,
    this.size = 42,
    this.isCircle = true,
    this.borderRadius = 14,
    this.color,
    this.muted = false,
  });

  final String fullName;
  final double size;
  final bool isCircle;
  final double borderRadius;
  final Color? color;
  final bool muted;

  static const List<Color> palette = [
    Color(0xFF3699ED),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  static Color colorFor(String seed) {
    if (seed.trim().isEmpty) return palette.first;
    final hash = seed.codeUnits.fold<int>(0, (prev, c) => prev + c);
    return palette[hash % palette.length];
  }

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = muted ? AppColors.placeholder : (color ?? colorFor(fullName));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: muted
            ? const Color(0xFFF1F5F9)
            : Color.alphaBlend(baseColor.withValues(alpha: 0.14), AppColors.white),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Text(
        initialsOf(fullName),
        style: TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: size * 0.35,
          fontWeight: FontWeight.w800,
          color: baseColor,
        ),
      ),
    );
  }
}