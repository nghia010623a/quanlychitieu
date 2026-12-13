import 'package:flutter/material.dart';

import '../../../app/router/app_routes.dart';
import '../../auth/data/repositories/AuthRepo.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({required this.authRepo, super.key});

  final AuthRepo authRepo;

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  Future<void> _login() async {
    final identifier = _emailController.text.trim();
    final password = _passwordController.text;
    if (identifier.isEmpty || password.isEmpty) {
      setState(
        () => _errorMessage = 'Vui lòng nhập email/tên đăng nhập và mật khẩu.',
      );
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await widget.authRepo.login(nickname: identifier, password: password);
      if (widget.authRepo.authSession.currentUser?.role != 'ADMIN') {
        await widget.authRepo.logout();
        if (mounted) {
          setState(
            () => _errorMessage = 'Tài khoản này chưa được cấp quyền quản trị.',
          );
        }
        return;
      }
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.adminDashboard, (_) => false);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FE),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Tự động chuyển sang giao diện dọc nếu màn hình nhỏ hơn 900px
          final isDesktop = constraints.maxWidth >= 900;

          if (isDesktop) {
            return Row(
              children: [
                // Cột trái: Thông tin giới thiệu (chiếm 48% chiều rộng)
                Expanded(flex: 48, child: _buildLeftBrandingPanel()),
                // Cột phải: Form đăng nhập (chiếm 52% chiều rộng)
                Expanded(flex: 52, child: _buildRightLoginForm()),
              ],
            );
          } else {
            return SingleChildScrollView(
              child: Column(
                children: [
                  _buildRightLoginForm(isCompact: true),
                  _buildLeftBrandingPanel(isCompact: true),
                ],
              ),
            );
          }
        },
      ),
    );
  }

  // PANEL BÊN TRÁI (Màu xanh nhạt #DCEBFA)
  Widget _buildLeftBrandingPanel({bool isCompact = false}) {
    return Container(
      color: const Color(0xFFDCEBFA),
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 24 : 56,
        vertical: isCompact ? 36 : 44,
      ),
      child: Center(
        // Giới hạn chiều rộng nội dung để không bị bè ra trên màn hình siêu rộng
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Header Logo
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC7E6D8),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.savings_rounded,
                      color: Color(0xFFD99B26),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'QUẢN TRỊ HỆ THỐNG',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF172B4D),
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),

              if (isCompact) const SizedBox(height: 32),

              // 2. Nội dung chính & Card trắng
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Vận hành an toàn.\nKết nối tin cậy.',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF172B4D),
                      height: 1.2,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Không gian quản trị dành riêng cho đội ngũ vận hành ứng dụng tài chính cá nhân.',
                    style: TextStyle(
                      fontSize: 15.5,
                      color: Color(0xFF4A5E7A),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Card trắng danh sách tính năng
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF172B4D)
                              .withValues(alpha: 0.03),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Một nơi để vận hành hiệu quả',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF172B4D),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildFeatureItem(
                          '01',
                          'Tổng quan vận hành & báo cáo dòng tiền',
                        ),
                        const SizedBox(height: 14),
                        _buildFeatureItem(
                          '02',
                          'Duyệt rút quỹ nhóm & giám sát giao dịch',
                        ),
                        const SizedBox(height: 14),
                        _buildFeatureItem(
                          '03',
                          'Quản lý người dùng, phân quyền & danh mục',
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (isCompact) const SizedBox(height: 32),

              // 3. Footer trái
              const Text(
                'Cổng nội bộ · Chỉ dành cho người được cấp quyền',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF5E718D)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(String number, String text) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFE5EFFC),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF28559A),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF172B4D),
            ),
          ),
        ),
      ],
    );
  }

  // PANEL BÊN PHẢI (Form đăng nhập trên nền #F4F8FE)
  Widget _buildRightLoginForm({bool isCompact = false}) {
    return Container(
      color: const Color(0xFFF4F8FE),
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 24 : 48,
        vertical: isCompact ? 48 : 32,
      ),
      child: Center(
        // Giới hạn chiều rộng form tối đa 420px để input không bị kéo dài quá mức
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge ADMIN CONSOLE
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3EEFC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'ADMIN CONSOLE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2B5BA9),
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Tiêu đề
              const Text(
                'Chào mừng trở lại',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF172B4D),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Đăng nhập bằng tài khoản quản trị của bạn.',
                style: TextStyle(fontSize: 14.5, color: Color(0xFF5E718D)),
              ),
              const SizedBox(height: 36),

              // Input Email
              const Text(
                'Email hoặc tên đăng nhập',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF172B4D),
                ),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _emailController,
                hintText: 'admin@taichinh.vn',
                keyboardType: TextInputType.emailAddress,
                onSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 22),

              // Input Mật khẩu
              const Text(
                'Mật khẩu',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF172B4D),
                ),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _passwordController,
                hintText: 'Nhập mật khẩu',
                obscureText: _obscurePassword,
                onSubmitted: (_) => _login(),
                suffix: IconButton(
                  tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Quên mật khẩu
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Vui lòng liên hệ quản trị hệ thống để đặt lại mật khẩu.',
                      ),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Quên mật khẩu?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF28559A),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              if (_errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEEEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFB93E49),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],

              // Nút đăng nhập gọi cùng AuthRepo và API xác thực của ứng dụng.
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7CB9EB),
                    foregroundColor: const Color(0xFF172B4D),
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Đăng nhập',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 22),

              // Ghi chú phía dưới nút
              const Text(
                'Chỉ tài khoản có vai trò ADMIN mới được truy cập.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF5E718D)),
              ),
              const SizedBox(height: 24),
              const Text(
                'Cần trợ giúp? Liên hệ quản trị hệ thống.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF5E718D)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffix,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172B4D).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        onSubmitted: onSubmitted,
        style: const TextStyle(fontSize: 14, color: Color(0xFF172B4D)),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          suffixIcon: suffix,
        ),
      ),
    );
  }
}
