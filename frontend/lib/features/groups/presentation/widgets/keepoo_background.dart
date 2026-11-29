import 'package:flutter/material.dart';
import '../../../../core/theme/app_design_tokens.dart';

class KeepooBackground extends StatelessWidget {
  final Widget child;
  const KeepooBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F8FD),
      child: Stack(
        children: [
          // Khối tròn mờ góc trên bên phải
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                color: Color(0xFFE3EEF9),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Khối tròn mờ góc dưới bên trái
          Positioned(
            bottom: -35,
            left: -35,
            child: Container(
              width: 125,
              height: 125,
              decoration: const BoxDecoration(
                color: Color(0xFFE3EEF9),
                shape: BoxShape.circle,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}