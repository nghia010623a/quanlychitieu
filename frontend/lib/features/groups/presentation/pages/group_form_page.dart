import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/group_remote_data_source.dart';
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

  final List<String> _purposes = ['Du lịch', 'Phòng trọ', 'Ăn uống', 'Gia đình', 'Khác'];
  String _selectedPurpose = 'Du lịch';
  bool _isSaving = false;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _disabledBtn = Color(0xFFC8D2DF);

  bool get _canSubmit => _nameController.text.trim().isNotEmpty && !_isSaving;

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
          SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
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
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9F0FA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, color: _navyText, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      'Tạo quỹ nhóm',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: _navyText,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Tên quỹ'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          onChanged: (_) => setState(() {}),
                          decoration: _whiteFieldDecoration(hintText: 'Nhập tên quỹ'),
                          validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên quỹ' : null,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Đặt tên để mọi người dễ nhận ra quỹ.',
                          style: TextStyle(fontSize: 12, color: _mutedText),
                        ),

                        const SizedBox(height: 20),

                        _buildLabel('Mục đích'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _purposes.map((purpose) {
                            final isSelected = _selectedPurpose == purpose;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedPurpose = purpose),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSelected ? _skyBlue : Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Text(
                                  purpose,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: _navyText,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 20),

                        _buildLabel('Mô tả kế hoạch (không bắt buộc)'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 4,
                          decoration: _whiteFieldDecoration(
                            hintText: 'Chia sẻ kế hoạch và cách sử dụng quỹ...',
                            borderRadius: 18,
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
                            backgroundColor: Colors.white,
                            foregroundColor: _navyText,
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
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _canSubmit ? _skyBlue : _disabledBtn,
                            foregroundColor: _canSubmit ? _navyText : _mutedText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onPressed: _canSubmit ? _submit : null,
                          child: _isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
                          )
                              : Text(
                            'Tạo quỹ',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _canSubmit ? _navyText : _mutedText,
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
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _navyText,
      ),
    );
  }

  InputDecoration _whiteFieldDecoration({required String hintText, double borderRadius = 16}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: _mutedText, fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: _skyBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
    );
  }
}