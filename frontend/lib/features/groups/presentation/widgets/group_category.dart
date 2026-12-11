import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Kiểu hiển thị (icon + màu) của từng danh mục quỹ.
class GroupCategoryStyle {
  const GroupCategoryStyle({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.gradient,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final List<Color> gradient;

  static const travel = GroupCategoryStyle(
    label: 'Du lịch',
    icon: Icons.flight_takeoff_rounded,
    bg: Color(0xFFE0F2FE),
    fg: Color(0xFF0369A1),
    gradient: [Color(0xFF7DC4FF), Color(0xFF3E8EF7)],
  );
  static const food = GroupCategoryStyle(
    label: 'Ăn uống',
    icon: Icons.restaurant_rounded,
    bg: Color(0xFFFFEFE0),
    fg: Color(0xFFC2410C),
    gradient: [Color(0xFFFFB86B), Color(0xFFF97316)],
  );
  static const rent = GroupCategoryStyle(
    label: 'Phòng trọ',
    icon: Icons.home_rounded,
    bg: Color(0xFFDCFCE7),
    fg: Color(0xFF15803D),
    gradient: [Color(0xFF6EE7B7), Color(0xFF10B981)],
  );
  static const family = GroupCategoryStyle(
    label: 'Gia đình',
    icon: Icons.favorite_rounded,
    bg: Color(0xFFFFE4E6),
    fg: Color(0xFFBE123C),
    gradient: [Color(0xFFFDA4AF), Color(0xFFF43F5E)],
  );
  static const general = GroupCategoryStyle(
    label: 'Quỹ chung',
    icon: Icons.savings_rounded,
    bg: Color(0xFFF3E8FF),
    fg: Color(0xFF7E22CE),
    gradient: [Color(0xFFC4A1FF), Color(0xFF8B65F6)],
  );

  /// Nhãn mục đích mà form tạo/sửa quỹ ghi vào đầu trường `purpose`.
  static GroupCategoryStyle? fromLabel(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'du lịch':
        return travel;
      case 'ăn uống':
        return food;
      case 'phòng trọ':
        return rent;
      case 'gia đình':
        return family;
      case 'khác':
      case 'quỹ chung':
        return general;
      default:
        return null;
    }
  }
}

/// Kết quả phân tích tên + mục đích của quỹ: danh mục và phần mô tả đã làm sạch.
class GroupCategoryInfo {
  const GroupCategoryInfo({required this.style, required this.description});

  final GroupCategoryStyle style;

  /// Mô tả thật của người dùng, đã bỏ các nhãn danh mục ("Du lịch ·", "Phòng trọ ·"...).
  final String description;

  static const String _separator = '·';

  /// `purpose` có dạng "<Nhãn> · <mô tả>". Nhãn ĐẦU TIÊN là danh mục mới nhất
  /// người dùng đã chọn, nên nó quyết định icon (kể cả khi phía sau còn sót
  /// nhãn cũ như "Du lịch" từ những lần sửa trước).
  factory GroupCategoryInfo.of(String groupName, String? purpose) {
    final raw = purpose?.trim() ?? '';
    final segments = raw
        .split(_separator)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    GroupCategoryStyle? style;
    final descriptionParts = <String>[];
    for (final seg in segments) {
      final matched = GroupCategoryStyle.fromLabel(seg);
      if (matched != null) {
        style ??= matched;
      } else if (!descriptionParts.contains(seg)) {
        descriptionParts.add(seg);
      }
    }

    style ??= _inferFromText('$groupName $raw');
    return GroupCategoryInfo(
      style: style,
      description: descriptionParts.join(' $_separator '),
    );
  }

  /// Dự phòng cho quỹ cũ chưa có nhãn danh mục: đoán theo từ khóa.
  static GroupCategoryStyle _inferFromText(String source) {
    final text = source.toLowerCase();
    if (text.contains('du lịch') || text.contains('đà lạt') || text.contains('đi chơi')) {
      return GroupCategoryStyle.travel;
    }
    if (text.contains('trọ') || text.contains('nhà') || text.contains('điện')) {
      return GroupCategoryStyle.rent;
    }
    if (text.contains('ăn') || text.contains('tiệc') || text.contains('nhậu')) {
      return GroupCategoryStyle.food;
    }
    if (text.contains('gia đình')) {
      return GroupCategoryStyle.family;
    }
    return GroupCategoryStyle.general;
  }
}

/// Ô icon bo góc có gradient theo danh mục.
class GroupCategoryTile extends StatelessWidget {
  const GroupCategoryTile({super.key, required this.style, required this.size});

  final GroupCategoryStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: style.gradient,
        ),
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: style.gradient.last.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(style.icon, color: AppColors.white, size: size * 0.5),
    );
  }
}
