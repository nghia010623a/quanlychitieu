import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF72B3F2);        // Xanh dương chủ đạo Figma Keepoo
  static const Color primaryDark = Color(0xFF4A94E0);    // Xanh dương nhấn đậm
  static const Color secondary = Color(0xFF7BB8F5);      // Xanh phụ / bong bóng trang trí
  static const Color background = Color(0xFFEAF3FC);     // Màu nền mặc định (tương thích ngược)
  static const Color bgTop = Color(0xFFEAF3FC);          // Nền gradient trên
  static const Color bgBottom = Color(0xFFF6FAFF);       // Nền gradient dưới
  static const Color surface = Colors.white;             // Nền thẻ Card, ô Input
  static const Color borderLight = Color(0xFFDCE8F6);    // Viền mảnh ô nhập liệu/thẻ
  static const Color textPrimary = Color(0xFF1F2937);    // Chữ chính
  static const Color textSecondary = Color(0xFF7A869A);  // Chữ phụ
  static const Color success = Color(0xFF34C77B);        // Xanh lá (+)
  static const Color error = Color(0xFFEF5350);          // Đỏ cảnh báo / hủy
  static const Color blobBlue = Color(0xFF7BB8F5);
}

class AppSpacing {
  static const double screenPadding = 16.0;
  static const double cardRadius = 20.0;
  static const double inputRadius = 24.0;
}

class AppDecorations {
  static BoxDecoration get cardDecoration => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
    border: Border.all(color: AppColors.borderLight, width: 1),
    boxShadow: const [
      BoxShadow(
        color: Color(0x0F3B82F6),
        blurRadius: 18,
        offset: Offset(0, 6),
      ),
    ],
  );

  static InputDecoration inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      prefixIcon: Icon(prefixIcon, color: AppColors.primary, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        borderSide: const BorderSide(color: AppColors.error, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}