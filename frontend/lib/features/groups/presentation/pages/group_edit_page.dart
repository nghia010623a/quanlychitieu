import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/keepoo_background.dart';

class GroupEditPage extends StatefulWidget {
  const GroupEditPage({
    super.key,
    required this.group,
    this.groupDataSource,
  });

  final FinanceGroupModel group;
  final GroupRemoteDataSource? groupDataSource;

  @override
  State<GroupEditPage> createState() => _GroupEditPageState();
}

class _GroupEditPageState extends State<GroupEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _purposeController;
  late final GroupRemoteDataSource _groupDataSource;

  bool _isSaving = false;

  static const Color _blue = Color(0xFF3E8EF7);
  static const Color _disabledBtn = Color(0xFFC8D2DF);

  static const List<String> _purposeSuggestions = [
    'Du lịch',
    'Ăn uống',
    'Phòng trọ',
    'Gia đình',
    'Tiết kiệm chung',
  ];

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _nameController = TextEditingController(text: widget.group.groupName);
    _purposeController = TextEditingController(text: widget.group.purpose ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final newName = _nameController.text.trim();
    final newPurpose = _purposeController.text.trim();
    final oldName = widget.group.groupName.trim();
    final oldPurpose = (widget.group.purpose ?? '').trim();
    return newName != oldName || newPurpose != oldPurpose;
  }

  bool get _canSave =>
      _nameController.text.trim().isNotEmpty && _hasChanges && !_isSaving;

  _EditCategoryPreview _previewCategory() {
    final text = '${_nameController.text} ${_purposeController.text}'.toLowerCase();
    if (text.contains('du lịch') || text.contains('đà lạt') || text.contains('đi chơi')) {
      return const _EditCategoryPreview(
        icon: Icons.flight_takeoff_rounded,
        gradient: [Color(0xFF7DC4FF), Color(0xFF3E8EF7)],
      );
    }
    if (text.contains('ăn') || text.contains('tiệc') || text.contains('nhậu')) {
      return const _EditCategoryPreview(
        icon: Icons.restaurant_rounded,
        gradient: [Color(0xFFFFB86B), Color(0xFFF97316)],
      );
    }
    if (text.contains('trọ') || text.contains('nhà') || text.contains('điện')) {
      return const _EditCategoryPreview(
        icon: Icons.home_rounded,
        gradient: [Color(0xFF6EE7B7), Color(0xFF10B981)],
      );
    }
    if (text.contains('gia đình')) {
      return const _EditCategoryPreview(
        icon: Icons.favorite_rounded,
        gradient: [Color(0xFFFDA4AF), Color(0xFFF43F5E)],
      );
    }
    return const _EditCategoryPreview(
      icon: Icons.savings_rounded,
      gradient: [Color(0xFFC4A1FF), Color(0xFF8B65F6)],
    );
  }

  void _applySuggestion(String tag) {
    final current = _purposeController.text.trim();
    if (current.isEmpty) {
      _purposeController.text = tag;
    } else if (!current.toLowerCase().startsWith(tag.toLowerCase())) {
      _purposeController.text = '$tag · $current';
    }
    _purposeController.selection = TextSelection.fromPosition(
      TextPosition(offset: _purposeController.text.length),
    );
    setState(() {});
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_canSave) return;
    setState(() => _isSaving = true);
    try {
      final updated = await _groupDataSource.updateGroup(
        groupId: widget.group.groupId,
        groupName: _nameController.text.trim(),
        purpose: _purposeController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật thông tin quỹ!')),
      );
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Không thể cập nhật thông tin quỹ';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewCategory();
    final previewName = _nameController.text.trim().isEmpty
        ? 'Tên quỹ nhóm'
        : _nameController.text.trim();
    final previewPurpose = _purposeController.text.trim().isEmpty
        ? 'Chưa có mô tả mục đích quỹ'
        : _purposeController.text.trim();

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Column(
            children: [
              const GroupTopBar(title: 'Chỉnh sửa quỹ'),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Thẻ xem trước trực tiếp (Live Preview)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppColors.white, Color(0xFFEEF5FF)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFDCE8F8), width: 1.2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0E1E293B),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: preview.gradient,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: preview.gradient.last.withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Icon(preview.icon, color: AppColors.white, size: 26),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      previewName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      previewPurpose,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Trưởng quỹ',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF7E22CE),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // 2. Form chỉnh sửa tên quỹ & mục đích
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFE8EFF8), width: 1.2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D1E293B),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tên quỹ nhóm',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _nameController,
                                maxLength: 90,
                                textCapitalization: TextCapitalization.sentences,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                                decoration: _fieldDecoration(
                                  hintText: 'Nhập tên quỹ nhóm...',
                                  prefixIcon: Icons.savings_outlined,
                                ),
                                validator: (v) {
                                  final val = v?.trim() ?? '';
                                  if (val.isEmpty) return 'Tên quỹ nhóm không được để trống';
                                  if (val.length > 90) return 'Tên quỹ không vượt quá 90 ký tự';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tên ví nhóm sẽ tự động đồng bộ theo tên quỹ mới.',
                                style: TextStyle(fontSize: 12, color: AppColors.muted),
                              ),

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Divider(height: 1, color: Color(0xFFEEF2F6)),
                              ),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Mục đích & mô tả quỹ',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  if (_purposeController.text.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        _purposeController.clear();
                                        setState(() {});
                                      },
                                      child: const Text(
                                        'Xóa nội dung',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _blue,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _purposeSuggestions.map((tag) {
                                  final active = _purposeController.text
                                      .trim()
                                      .toLowerCase()
                                      .startsWith(tag.toLowerCase());
                                  return GestureDetector(
                                    onTap: () => _applySuggestion(tag),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? const Color(0xFFE0F2FE)
                                            : const Color(0xFFF4F7FB),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: active
                                              ? const Color(0xFF7DD3FC)
                                              : const Color(0xFFE6EDF5),
                                        ),
                                      ),
                                      child: Text(
                                        tag,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight:
                                          active ? FontWeight.w700 : FontWeight.w600,
                                          color: active
                                              ? const Color(0xFF0284C7)
                                              : AppColors.muted,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _purposeController,
                                maxLines: 3,
                                maxLength: 255,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(fontSize: 14, color: AppColors.navy),
                                decoration: _fieldDecoration(
                                  hintText: 'Nhập mục đích sử dụng quỹ (không bắt buộc)...',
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

              // 3. Hàng nút dưới đáy: Hủy | Lưu thay đổi
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.white,
                            foregroundColor: AppColors.navy,
                            side: const BorderSide(color: Color(0xFFDCE8F8)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: _isSaving ? null : () => Navigator.pop(context),
                          child: const Text(
                            'Hủy',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: _canSave
                              ? const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF63ADFA), Color(0xFF3E8EF7)],
                          )
                              : null,
                          color: _canSave ? null : _disabledBtn,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: _canSave
                              ? const [
                            BoxShadow(
                              color: Color(0x383E8EF7),
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ]
                              : null,
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: _canSave ? _submit : null,
                          icon: _isSaving
                              ? const SizedBox.shrink()
                              : Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: _canSave ? AppColors.white : AppColors.muted,
                          ),
                          label: _isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.white,
                            ),
                          )
                              : Text(
                            'Lưu thay đổi',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: _canSave ? AppColors.white : AppColors.muted,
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

  InputDecoration _fieldDecoration({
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
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: _blue, size: 20) : null,
      filled: true,
      fillColor: const Color(0xFFF6F9FD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: Color(0xFFE3ECF8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: _blue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
      ),
    );
  }
}

class _EditCategoryPreview {
  const _EditCategoryPreview({
    required this.icon,
    required this.gradient,
  });

  final IconData icon;
  final List<Color> gradient;
}