import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/storage/auth_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/AuthRepo.dart';

class ProfileWidget extends StatefulWidget {
  const ProfileWidget({this.authRepo, super.key});

  final AuthRepo? authRepo;

  @override
  State<ProfileWidget> createState() => _ProfileWidgetState();
}

class _ProfileWidgetState extends State<ProfileWidget> {
  late final AuthRepo _authRepo;
  AuthUser? _user;
  bool _isLoadingUser = false;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _authRepo = widget.authRepo ?? AuthRepo();
    _user = _authRepo.authSession.currentUser;
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    setState(() => _isLoadingUser = true);
    try {
      final fetchedUser = await _authRepo.fetchCurrentUser();
      if (!mounted) return;
      setState(() {
        _user = fetchedUser;
      });
    } catch (_) {
      // Giữ lại dữ liệu từ session hiện tại nếu gọi API lỗi
    } finally {
      if (mounted) {
        setState(() => _isLoadingUser = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Đăng xuất',
          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Keepoo không?',
          style: TextStyle(color: AppColors.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Hủy',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Đăng xuất',
              style: TextStyle(
                color: Color(0xFFD9383A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoggingOut = true);
    try {
      await _authRepo.logout();
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  Future<void> _editProfile() async {
    final fullNameController = TextEditingController(
      text: _user?.fullName ?? '',
    );
    final emailController = TextEditingController(text: _user?.email ?? '');
    final phoneController = TextEditingController(text: _user?.phone ?? '');
    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sửa hồ sơ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: fullNameController,
                decoration: const InputDecoration(labelText: 'Họ và tên'),
              ),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Số điện thoại'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (shouldSave == true) {
      try {
        final updated = await _authRepo.updateProfile(
          fullName: fullNameController.text,
          email: emailController.text,
          phone: phoneController.text,
        );
        if (mounted) setState(() => _user = updated);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString()),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
    fullNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Dùng dữ liệu phiên hiện tại trong lúc tải hồ sơ từ máy chủ.
    final displayName = _user?.fullName.isNotEmpty == true
        ? _user!.fullName
        : (_user?.nickname ?? 'Tài khoản Keepoo');
    final joinedDate = _formatJoinedDate(_user?.createdAt);
    final email = _user?.email ?? 'Chưa cập nhật';
    final phone = _user?.phone ?? 'Chưa cập nhật';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadUserProfile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Tiêu đề trang
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Hồ sơ cá nhân',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (_isLoadingUser)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 22),

                // 2. Card thông tin chính (Avatar + Tên + Ngày tham gia + Sửa hồ sơ)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Avatar tròn
                      Container(
                        width: 82,
                        height: 82,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white,
                        ),
                        child: ClipOval(
                          child: const Icon(
                            Icons.person_rounded,
                            size: 54,
                            color: Color(0xFF2B2B2B),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Họ và tên
                      Text(
                        displayName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Ngày tham gia
                      Text(
                        'Tham gia từ $joinedDate',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Nút Sửa hồ sơ
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: _editProfile,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.white,
                            foregroundColor: AppColors.navy,
                            side: const BorderSide(
                              color: AppColors.borderStrong,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: const Text(
                            'Sửa hồ sơ',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // 3. Section: Thông tin cá nhân
                const Text(
                  'Thông tin cá nhân',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.borderStrong.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        icon: Icons.mail_outline_rounded,
                        label: 'Email',
                        value: email,
                        valueColor: AppColors.slate,
                        valueWeight: FontWeight.w500,
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.borderStrong.withValues(alpha: 0.55),
                      ),
                      _buildInfoRow(
                        icon: Icons.phone_outlined,
                        label: 'Số điện thoại',
                        value: phone,
                        valueColor: AppColors.navy,
                        valueWeight: FontWeight.w700,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // 4. Section: Bảo mật và thông báo
                const Text(
                  'Bảo mật và thông báo',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.borderStrong.withValues(alpha: 0.7),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildActionRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Đổi mật khẩu',
                        subtitle: 'Bảo vệ tài khoản của bạn',
                        onTap: () {
                          Navigator.of(context)
                              .pushNamed(AppRoutes.changePassword);
                        },
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.borderStrong.withValues(alpha: 0.55),
                      ),
                      _buildActionRow(
                        icon: Icons.notifications_none_rounded,
                        title: 'Cài đặt thông báo',
                        subtitle: 'Giao dịch, ngân sách và kết nối',
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Cài đặt thông báo chưa được hỗ trợ.',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                if (_user?.role == 'ADMIN') ...[
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.borderStrong.withValues(alpha: 0.7),
                      ),
                    ),
                    child: _buildActionRow(
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Quản trị hệ thống',
                      subtitle: 'Tổng quan, người dùng, rút quỹ & báo cáo',
                      onTap: () =>
                          Navigator.of(context)
                              .pushNamed(AppRoutes.adminDashboard),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // 5. Nút Đăng xuất
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isLoggingOut ? null : _handleLogout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFDECEC),
                      foregroundColor: const Color(0xFFD9383A),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: _isLoggingOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFD9383A),
                            ),
                          )
                        : const Icon(
                            Icons.logout_rounded,
                            size: 20,
                            color: Color(0xFFD9383A),
                          ),
                    label: const Text(
                      'Đăng xuất',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFD9383A),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 36),

                // 6. Footer mờ phía dưới
                const Center(
                  child: Text(
                    'Keepoo - Quản lý chi tiêu thông minh',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.placeholder,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color valueColor,
    required FontWeight valueWeight,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: valueWeight,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }

  String _formatJoinedDate(DateTime? value) {
    if (value == null) return 'Chưa có thông tin';
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}
