import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/keepoo_background.dart';

class GroupFormPage extends StatefulWidget {
  const GroupFormPage({super.key, this.groupDataSource});

  final GroupRemoteDataSource? groupDataSource;

  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final GroupRemoteDataSource _dataSource;

  final List<_PurposeOption> _purposes = const [
    _PurposeOption(label: 'Du lịch', icon: Icons.flight_takeoff_rounded),
    _PurposeOption(label: 'Phòng trọ', icon: Icons.home_work_outlined),
    _PurposeOption(label: 'Ăn uống', icon: Icons.restaurant_rounded),
    _PurposeOption(label: 'Gia đình', icon: Icons.family_restroom_rounded),
    _PurposeOption(label: 'Khác', icon: Icons.auto_awesome_outlined),
  ];

  String _selectedPurpose = 'Du lịch';
  bool _isSaving = false;

  bool get _canSubmit => _nameController.text.trim().isNotEmpty && !_isSaving;

  IconData get _selectedPurposeIcon {
    return _purposes
        .firstWhere(
          (p) => p.label == _selectedPurpose,
      orElse: () => _purposes.first,
    )
        .icon;
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A1E293B),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _dataSource = widget.groupDataSource ?? GroupRemoteDataSource();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final desc = _descriptionController.text.trim();
      final combinedPurpose = desc.isEmpty ? _selectedPurpose : '$_selectedPurpose · $desc';

      await _dataSource.createGroup(
        name: _nameController.text.trim(),
        purpose: combinedPurpose,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tạo quỹ nhóm thành công!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        final msg = e is ApiException ? e.message : 'Không thể tạo quỹ nhóm';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previewName = _nameController.text.trim().isEmpty
        ? 'Tên quỹ nhóm của bạn'
        : _nameController.text.trim();
    final hasCustomName = _nameController.text.trim().isNotEmpty;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Column(
            children: [
              const GroupTopBar(title: 'Tạo quỹ nhóm', bottomPadding: 10),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppColors.white, Color(0xFFF0F6FF)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFDCE7F5)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A1E293B),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  _selectedPurposeIcon,
                                  color: const Color(0xFF3699ED),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      previewName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: hasCustomName
                                            ? AppColors.navy
                                            : AppColors.navy.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDBEAFE),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            _selectedPurpose,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF3699ED),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          '· Trưởng quỹ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Tên quỹ'),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.sentences,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                                decoration: _innerFieldDecoration(
                                  hintText: 'Ví dụ: Du lịch Đà Lạt, Tiền trọ T12...',
                                  prefixIcon: Icons.savings_outlined,
                                ),
                                validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên quỹ' : null,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Đặt tên ngắn gọn để các thành viên dễ nhận diện.',
                                style: TextStyle(fontSize: 12, color: AppColors.muted),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                              ),
                              _buildLabel('Mục đích sử dụng'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _purposes.map((item) {
                                  final isSelected = _selectedPurpose == item.label;
                                  return GestureDetector(
                                    onTap: () => setState(() => _selectedPurpose = item.label),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primary
                                            : const Color(0xFFF4F7FB),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF72A8E5)
                                              : const Color(0xFFE6EDF5),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            item.icon,
                                            size: 16,
                                            color: isSelected ? AppColors.navy : AppColors.muted,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            item.label,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight:
                                              isSelected ? FontWeight.w800 : FontWeight.w600,
                                              color: AppColors.navy,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: _cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildLabel('Mô tả kế hoạch'),
                                  const Text(
                                    'Không bắt buộc',
                                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 3,
                                maxLength: 150,
                                style: const TextStyle(fontSize: 14, color: AppColors.navy),
                                decoration: _innerFieldDecoration(
                                  hintText: 'Chia sẻ mục tiêu đóng góp và cách chi tiêu của nhóm...',
                                  borderRadius: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.white,
                            foregroundColor: AppColors.navy,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Hủy',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                            _canSubmit ? AppColors.primary : AppColors.disabledSurface,
                            foregroundColor: _canSubmit ? AppColors.navy : AppColors.muted,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onPressed: _canSubmit ? _submit : null,
                          icon: _isSaving
                              ? const SizedBox.shrink()
                              : Icon(
                            Icons.add_circle_outline_rounded,
                            size: 20,
                            color: _canSubmit ? AppColors.navy : AppColors.muted,
                          ),
                          label: _isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.navy,
                            ),
                          )
                              : Text(
                            'Tạo quỹ',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _canSubmit ? AppColors.navy : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: AppColors.navy,
      ),
    );
  }

  InputDecoration _innerFieldDecoration({
    required String hintText,
    IconData? prefixIcon,
    double borderRadius = 14,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: AppColors.muted,
        fontSize: 13.5,
        fontWeight: FontWeight.normal,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: const Color(0xFF3699ED), size: 20)
          : null,
      filled: true,
      fillColor: const Color(0xFFF6F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: Color(0xFFE8EEF5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
    );
  }
}

class _PurposeOption {
  final String label;
  final IconData icon;

  const _PurposeOption({required this.label, required this.icon});
}