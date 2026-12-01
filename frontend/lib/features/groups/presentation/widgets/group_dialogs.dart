import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dialog.dart';

/// Dialog xác nhận hủy kết bạn.
Future<bool> showUnfriendDialog(
    BuildContext context, {
      required String friendName,
    }) {
  return showAppDialog(
    context,
    icon: Icons.person_remove_outlined,
    iconColor: AppColors.danger,
    iconBackgroundColor: AppColors.shoppingSurface,
    title: 'Hủy kết bạn với $friendName?',
    message:
    'Hai bạn sẽ không còn thấy nhau trong danh sách bạn bè. Bạn vẫn có thể gửi lời mời lại sau.',
    confirmLabel: 'Hủy kết bạn',
    confirmBackgroundColor: AppColors.danger,
    confirmForegroundColor: AppColors.white,
    cancelLabel: 'Không',
  );
}

/// Dialog xác nhận chuyển quyền chủ nhóm.
Future<bool> showTransferOwnerDialog(
    BuildContext context, {
      required String memberName,
    }) {
  return showAppDialog(
    context,
    icon: Icons.manage_accounts_outlined,
    iconColor: AppColors.navy,
    iconBackgroundColor: AppColors.primarySoft,
    title: 'Chuyển quyền chủ nhóm cho $memberName?',
    message:
    'Bạn sẽ trở thành thành viên thường và không còn quyền quản lý thành viên của quỹ này.',
    confirmLabel: 'Chuyển quyền',
    confirmBackgroundColor: AppColors.primary,
    confirmForegroundColor: AppColors.navy,
    cancelLabel: 'Không',
  );
}

/// Dialog xác nhận xóa thành viên khỏi quỹ.
Future<bool> showRemoveMemberDialog(
    BuildContext context, {
      required String memberName,
    }) {
  return showAppDialog(
    context,
    icon: Icons.person_remove_outlined,
    iconColor: AppColors.danger,
    iconBackgroundColor: AppColors.shoppingSurface,
    title: 'Xóa $memberName khỏi quỹ?',
    message:
    'Thành viên này sẽ không còn thấy quỹ trong danh sách của họ. Bạn vẫn có thể mời lại sau.',
    confirmLabel: 'Xóa khỏi quỹ',
    confirmBackgroundColor: AppColors.danger,
    confirmForegroundColor: AppColors.white,
    cancelLabel: 'Không',
  );
}