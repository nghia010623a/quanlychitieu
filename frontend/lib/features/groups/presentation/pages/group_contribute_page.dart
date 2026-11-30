import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/group_wallet_picker_sheet.dart';
import '../widgets/keepoo_background.dart';

class GroupContributePage extends StatefulWidget {
  final FinanceGroupModel group;
  final double currentGroupBalance;
  final GroupRemoteDataSource? groupDataSource;

  const GroupContributePage({
    super.key,
    required this.group,
    required this.currentGroupBalance,
    this.groupDataSource,
  });

  @override
  State<GroupContributePage> createState() => _GroupContributePageState();
}

class _GroupContributePageState extends State<GroupContributePage> {
  late final GroupRemoteDataSource _groupDataSource;
  final _amountCtrl = TextEditingController(text: '500000');
  final _noteCtrl = TextEditingController();

  List<PersonalWalletOptionModel> _personalWallets = [];
  int _selectedWalletIndex = 0;
  bool _isLoadingWallets = true;

  final List<double> _quickAmounts = const [100000, 200000, 500000, 1000000];
  bool _isSubmitting = false;

  static const Color _errorRed = Color(0xFFC94A4A);

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _loadWallets();
  }

  Future<void> _loadWallets() async {
    try {
      final wallets = await _groupDataSource.getPersonalWallets();
      if (!mounted) return;
      setState(() {
        _personalWallets = wallets;
        _isLoadingWallets = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingWallets = false);
    }
  }

  double get _enteredAmount {
    final clean = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(clean) ?? 0.0;
  }

  PersonalWalletOptionModel? get _selectedWallet =>
      _personalWallets.isNotEmpty && _selectedWalletIndex < _personalWallets.length
          ? _personalWallets[_selectedWalletIndex]
          : null;

  double get _walletBalance => _selectedWallet?.balance ?? 0.0;
  String get _walletName => _selectedWallet?.walletName ?? 'Ví cá nhân mặc định';

  bool get _isInsufficient => _selectedWallet != null && _enteredAmount > _walletBalance;
  bool get _canConfirm => _enteredAmount > 0 && !_isInsufficient && !_isSubmitting;

  void _selectQuickAmount(double val) {
    final raw = val.toInt().toString();
    setState(() {
      _amountCtrl.value = TextEditingValue(
        text: raw,
        selection: TextSelection.collapsed(offset: raw.length),
      );
    });
  }

  void _clearAmount() {
    setState(() {
      _amountCtrl.clear();
    });
  }

  Future<void> _showWalletPicker() async {
    if (_personalWallets.isEmpty) return;
    final pickedIndex = await showGroupWalletPickerSheet(
      context,
      wallets: _personalWallets,
      selectedIndex: _selectedWalletIndex,
    );
    if (pickedIndex != null && mounted) {
      setState(() => _selectedWalletIndex = pickedIndex);
    }
  }

  Future<void> _confirmContribute() async {
    if (!_canConfirm) return;
    setState(() => _isSubmitting = true);
    try {
      final note = _noteCtrl.text.trim();
      await _groupDataSource.contributeToGroup(
        widget.group.groupId,
        sourceWalletId: _selectedWallet?.walletId,
        amount: _enteredAmount,
        note: note,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đóng góp vào quỹ thành công!')),
        );
        Navigator.pop(context, _enteredAmount);
      }
    } catch (e) {
      if (mounted) {
        final msg = e is ApiException ? e.message : 'Đóng góp thất bại, vui lòng thử lại';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: _errorRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.group.targetAmount;
    final remaining = (target - widget.currentGroupBalance).clamp(0.0, double.infinity);
    final progress = target > 0 ? (widget.currentGroupBalance / target).clamp(0.0, 1.0) : 0.0;
    final afterBalance = widget.currentGroupBalance + _enteredAmount;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Column(
            children: [
              const GroupTopBar(title: 'Thêm tiền vào quỹ'),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.white, Color(0xFFF1F7FF)],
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
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.savings_outlined,
                                    color: Color(0xFF3699ED),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.group.groupName,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        target > 0
                                            ? '${CurrencyFormatter.formatVnd(widget.currentGroupBalance)} / ${CurrencyFormatter.formatVnd(target)} · còn ${CurrencyFormatter.formatVnd(remaining)}'
                                            : 'Số dư quỹ hiện tại: ${CurrencyFormatter.formatVnd(widget.currentGroupBalance)}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (target > 0) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: AppColors.progressTrack,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    Color(0xFF3699ED),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: _isInsufficient ? const Color(0xFFFFFAFA) : AppColors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: _isInsufficient ? _errorRed : const Color(0xFFEEF2F6),
                            width: _isInsufficient ? 1.4 : 1,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A1E293B),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Số tiền góp',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                                if (_enteredAmount > 0 && !_isInsufficient)
                                  Text(
                                    'Sau góp: ${CurrencyFormatter.formatVnd(afterBalance)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF3699ED),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Flexible(
                                        child: IntrinsicWidth(
                                          child: TextField(
                                            controller: _amountCtrl,
                                            keyboardType: TextInputType.number,
                                            autocorrect: false,
                                            enableSuggestions: false,
                                            inputFormatters: [
                                              FilteringTextInputFormatter.digitsOnly,
                                              LengthLimitingTextInputFormatter(12),
                                            ],
                                            onChanged: (_) => setState(() {}),
                                            style: TextStyle(
                                              fontSize: 30,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.5,
                                              color: _isInsufficient
                                                  ? _errorRed
                                                  : AppColors.navy,
                                            ),
                                            decoration: const InputDecoration(
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                              border: InputBorder.none,
                                              hintText: '0',
                                              hintStyle: TextStyle(color: Color(0xFFCBD5E1)),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'đ',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: _isInsufficient
                                              ? _errorRed
                                              : AppColors.navy,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_amountCtrl.text.isNotEmpty)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: _clearAmount,
                                    child: Container(
                                      width: 26,
                                      height: 26,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF1F5F9),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (_isInsufficient) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2).withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded, size: 16, color: _errorRed),
                                    SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Số dư Ví cá nhân không đủ để thực hiện đóng góp',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _errorRed,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: List.generate(_quickAmounts.length, (i) {
                                final amt = _quickAmounts[i];
                                final isSelected = _enteredAmount == amt;
                                final label = CurrencyFormatter.formatVnd(amt, withSymbol: false);
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: i < _quickAmounts.length - 1 ? 6 : 0,
                                    ),
                                    child: GestureDetector(
                                      onTap: () => _selectQuickAmount(amt),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 150),
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.primarySoft,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight:
                                            isSelected ? FontWeight.w800 : FontWeight.w600,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: _showWalletPicker,
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A1E293B),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nguồn tiền',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _isLoadingWallets
                                  ? const LinearProgressIndicator(color: AppColors.primary)
                                  : Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.account_balance_wallet_outlined,
                                      color: Color(0xFF3699ED),
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _walletName,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _selectedWallet == null
                                              ? 'Hệ thống tự động trừ ví cá nhân hoạt động'
                                              : _isInsufficient
                                              ? 'Số dư: ${CurrencyFormatter.formatVnd(_walletBalance)} · không đủ'
                                              : 'Số dư khả dụng: ${CurrencyFormatter.formatVnd(_walletBalance)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _isInsufficient
                                                ? _errorRed
                                                : AppColors.muted,
                                            fontWeight: _isInsufficient
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_personalWallets.length > 1)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primarySoft,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Đổi ví',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Ghi chú (không bắt buộc)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A1E293B),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _noteCtrl,
                          decoration: InputDecoration(
                            hintText: 'Ví dụ: Góp tiền thuê homestay',
                            hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                            prefixIcon: const Icon(
                              Icons.edit_note_rounded,
                              color: AppColors.muted,
                              size: 21,
                            ),
                            filled: true,
                            fillColor: AppColors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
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
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                            _canConfirm ? AppColors.primary : AppColors.disabledSurface,
                            foregroundColor: _canConfirm ? AppColors.navy : AppColors.muted,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onPressed: _canConfirm ? _confirmContribute : null,
                          child: _isSubmitting
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.navy,
                            ),
                          )
                              : Text(
                            'Xác nhận góp',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _canConfirm ? AppColors.navy : AppColors.muted,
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
}