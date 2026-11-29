// import 'package:flutter/material.dart';
// import '../../../../core/utils/currency_formatter.dart';
// import '../../data/datasources/group_remote_data_source.dart';
// import '../../data/models/group_models.dart';
// import '../widgets/keepoo_background.dart';
//
// class _WalletOption {
//   final int id;
//   final String name;
//   final double balance;
//
//   const _WalletOption({
//     required this.id,
//     required this.name,
//     required this.balance,
//   });
// }
//
// class GroupContributePage extends StatefulWidget {
//   final FinanceGroupModel group;
//   final double currentGroupBalance;
//
//   const GroupContributePage({
//     super.key,
//     required this.group,
//     required this.currentGroupBalance,
//   });
//
//   @override
//   State<GroupContributePage> createState() => _GroupContributePageState();
// }
//
// class _GroupContributePageState extends State<GroupContributePage> {
//   final _groupDataSource = GroupRemoteDataSource();
//   final _amountCtrl = TextEditingController(text: '500000');
//   final _noteCtrl = TextEditingController();
//
//   final List<_WalletOption> _personalWallets = const [
//     _WalletOption(id: 1, name: 'Ví tiết kiệm', balance: 4200000.0),
//     _WalletOption(id: 2, name: 'Ví tiền mặt', balance: 1500000.0),
//   ];
//   int _selectedWalletIndex = 0;
//
//   final List<double> _quickAmounts = const [100000, 200000, 500000, 1000000];
//   bool _isSubmitting = false;
//
//   static const Color _navyText = Color(0xFF182232);
//   static const Color _mutedText = Color(0xFF64748B);
//   static const Color _skyBlue = Color(0xFF8AB8EB);
//   static const Color _chipBg = Color(0xFFE8F1FC);
//   static const Color _errorRed = Color(0xFFC94A4A);
//   static const Color _disabledBtn = Color(0xFFC8D2DF);
//
//   double get _enteredAmount {
//     final clean = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
//     return double.tryParse(clean) ?? 0.0;
//   }
//
//   _WalletOption get _selectedWallet => _personalWallets[_selectedWalletIndex];
//   double get _walletBalance => _selectedWallet.balance;
//   String get _walletName => _selectedWallet.name;
//
//   bool get _isInsufficient => _enteredAmount > _walletBalance;
//   bool get _canConfirm => _enteredAmount > 0 && !_isInsufficient && !_isSubmitting;
//
//   void _selectQuickAmount(double val) {
//     setState(() {
//       _amountCtrl.text = val.toInt().toString();
//     });
//   }
//
//   void _showWalletPicker() {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.white,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//       ),
//       builder: (ctx) => Padding(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text(
//               'Chọn nguồn tiền',
//               style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _navyText),
//             ),
//             const SizedBox(height: 12),
//             ...List.generate(_personalWallets.length, (i) {
//               final w = _personalWallets[i];
//               return ListTile(
//                 contentPadding: EdgeInsets.zero,
//                 leading: Container(
//                   width: 42,
//                   height: 42,
//                   decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
//                   child: const Icon(Icons.account_balance_wallet_outlined, color: _navyText),
//                 ),
//                 title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700, color: _navyText)),
//                 subtitle: Text('Số dư: ${CurrencyFormatter.formatVnd(w.balance)}'),
//                 trailing: _selectedWalletIndex == i
//                     ? const Icon(Icons.check_circle, color: _skyBlue)
//                     : null,
//                 onTap: () {
//                   setState(() => _selectedWalletIndex = i);
//                   Navigator.pop(ctx);
//                 },
//               );
//             }),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Future<void> _confirmContribute() async {
//     if (!_canConfirm) return;
//     setState(() => _isSubmitting = true);
//     try {
//       final note = _noteCtrl.text.trim().isEmpty ? _walletName : _noteCtrl.text.trim();
//       await _groupDataSource.contributeToGroup(widget.group.groupId, _enteredAmount, note);
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Đóng góp vào quỹ thành công!')),
//         );
//         Navigator.pop(context, _enteredAmount);
//       }
//     } finally {
//       if (mounted) setState(() => _isSubmitting = false);
//     }
//   }
//
//   @override
//   void dispose() {
//     _amountCtrl.dispose();
//     _noteCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final target = widget.group.targetAmount;
//     final remaining = (target - widget.currentGroupBalance).clamp(0.0, double.infinity);
//     final progress = target > 0 ? (widget.currentGroupBalance / target).clamp(0.0, 1.0) : 0.0;
//
//     return Scaffold(
//       body: KeepooBackground(
//         child: SafeArea(
//           child: Column(
//             children: [
//               // 1. Header
//               Padding(
//                 padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
//                 child: Row(
//                   children: [
//                     InkWell(
//                       borderRadius: BorderRadius.circular(12),
//                       onTap: () => Navigator.pop(context),
//                       child: Container(
//                         width: 40,
//                         height: 40,
//                         decoration: BoxDecoration(
//                           color: const Color(0xFFE9F0FA),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: const Icon(Icons.arrow_back_rounded, color: _navyText, size: 20),
//                       ),
//                     ),
//                     const SizedBox(width: 14),
//                     const Text(
//                       'Thêm tiền vào quỹ',
//                       style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
//                     ),
//                   ],
//                 ),
//               ),
//
//               // 2. Nội dung cuộn
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.symmetric(horizontal: 20),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       // CARD 1: Thông tin quỹ nhận tiền
//                       Container(
//                         padding: const EdgeInsets.all(16),
//                         decoration: _cardDecoration(),
//                         child: Column(
//                           children: [
//                             Row(
//                               children: [
//                                 Container(
//                                   width: 44,
//                                   height: 44,
//                                   decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
//                                   child: const Icon(Icons.account_balance_wallet_outlined, color: _navyText, size: 22),
//                                 ),
//                                 const SizedBox(width: 12),
//                                 Expanded(
//                                   child: Column(
//                                     crossAxisAlignment: CrossAxisAlignment.start,
//                                     children: [
//                                       Text(
//                                         widget.group.groupName,
//                                         style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
//                                       ),
//                                       const SizedBox(height: 3),
//                                       Text(
//                                         '${CurrencyFormatter.formatVnd(widget.currentGroupBalance)} / ${CurrencyFormatter.formatVnd(target)} · còn ${CurrencyFormatter.formatVnd(remaining)}',
//                                         style: const TextStyle(fontSize: 11.5, color: _mutedText),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             const SizedBox(height: 12),
//                             ClipRRect(
//                               borderRadius: BorderRadius.circular(6),
//                               child: LinearProgressIndicator(
//                                 value: progress,
//                                 minHeight: 5,
//                                 backgroundColor: const Color(0xFFE7EEF6),
//                                 valueColor: const AlwaysStoppedAnimation<Color>(_skyBlue),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//
//                       const SizedBox(height: 16),
//
//                       // CARD 2: Số tiền góp
//                       Container(
//                         padding: const EdgeInsets.all(18),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(20),
//                           border: _isInsufficient ? Border.all(color: _errorRed, width: 1.4) : null,
//                           boxShadow: const [BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4))],
//                         ),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             const Text('Số tiền góp', style: TextStyle(fontSize: 13.5, color: _mutedText)),
//                             const SizedBox(height: 6),
//                             Row(
//                               crossAxisAlignment: CrossAxisAlignment.baseline,
//                               textBaseline: TextBaseline.alphabetic,
//                               children: [
//                                 IntrinsicWidth(
//                                   child: TextField(
//                                     controller: _amountCtrl,
//                                     keyboardType: TextInputType.number,
//                                     onChanged: (_) => setState(() {}),
//                                     style: TextStyle(
//                                       fontSize: 28,
//                                       fontWeight: FontWeight.w800,
//                                       color: _isInsufficient ? _errorRed : _navyText,
//                                     ),
//                                     decoration: const InputDecoration(
//                                       isDense: true,
//                                       contentPadding: EdgeInsets.zero,
//                                       border: InputBorder.none,
//                                       hintText: '0',
//                                     ),
//                                   ),
//                                 ),
//                                 const SizedBox(width: 6),
//                                 Text(
//                                   'đ',
//                                   style: TextStyle(
//                                     fontSize: 22,
//                                     fontWeight: FontWeight.w800,
//                                     color: _isInsufficient ? _errorRed : _navyText,
//                                     decoration: TextDecoration.underline,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             if (_isInsufficient) ...[
//                               const SizedBox(height: 8),
//                               const Row(
//                                 children: [
//                                   Icon(Icons.info_outline_rounded, size: 16, color: _errorRed),
//                                   SizedBox(width: 6),
//                                   Expanded(
//                                     child: Text(
//                                       'Số dư Ví cá nhân không đủ để thực hiện đóng góp',
//                                       style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _errorRed),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ],
//                             const SizedBox(height: 14),
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                               children: _quickAmounts.map((amt) {
//                                 final isSelected = _enteredAmount == amt;
//                                 final label = CurrencyFormatter.formatVnd(amt).replaceAll(' đ', '');
//                                 return GestureDetector(
//                                   onTap: () => _selectQuickAmount(amt),
//                                   child: Container(
//                                     padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
//                                     decoration: BoxDecoration(
//                                       color: isSelected ? _skyBlue : _chipBg,
//                                       borderRadius: BorderRadius.circular(18),
//                                     ),
//                                     child: Text(
//                                       label,
//                                       style: TextStyle(
//                                         fontSize: 12,
//                                         fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
//                                         color: _navyText,
//                                       ),
//                                     ),
//                                   ),
//                                 );
//                               }).toList(),
//                             ),
//                           ],
//                         ),
//                       ),
//
//                       const SizedBox(height: 16),
//
//                       // CARD 3: Nguồn tiền
//                       InkWell(
//                         borderRadius: BorderRadius.circular(20),
//                         onTap: _showWalletPicker,
//                         child: Container(
//                           padding: const EdgeInsets.all(18),
//                           decoration: _cardDecoration(),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               const Text('Nguồn tiền', style: TextStyle(fontSize: 13.5, color: _mutedText)),
//                               const SizedBox(height: 12),
//                               Row(
//                                 children: [
//                                   Container(
//                                     width: 42,
//                                     height: 42,
//                                     decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
//                                     child: const Icon(Icons.account_balance_wallet_outlined, color: _navyText, size: 20),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   Expanded(
//                                     child: Column(
//                                       crossAxisAlignment: CrossAxisAlignment.start,
//                                       children: [
//                                         Text(
//                                           _walletName,
//                                           style: const TextStyle(
//                                             fontSize: 14.5,
//                                             fontWeight: FontWeight.w800,
//                                             color: _navyText,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 3),
//                                         Text(
//                                           _isInsufficient
//                                               ? 'Số dư: ${CurrencyFormatter.formatVnd(_walletBalance)} · không đủ cho khoản này'
//                                               : 'Số dư: ${CurrencyFormatter.formatVnd(_walletBalance)}',
//                                           style: TextStyle(
//                                             fontSize: 12,
//                                             color: _isInsufficient ? _errorRed : _mutedText,
//                                             fontWeight: _isInsufficient ? FontWeight.w600 : FontWeight.normal,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                   const Icon(Icons.chevron_right_rounded, color: _mutedText),
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//
//                       const SizedBox(height: 18),
//
//                       // Ghi chú
//                       const Text(
//                         'Ghi chú (không bắt buộc)',
//                         style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _navyText),
//                       ),
//                       const SizedBox(height: 8),
//                       TextField(
//                         controller: _noteCtrl,
//                         decoration: InputDecoration(
//                           hintText: 'Ví dụ: Góp tiền thuê homestay',
//                           hintStyle: const TextStyle(color: _mutedText, fontSize: 13.5),
//                           filled: true,
//                           fillColor: Colors.white,
//                           contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(16),
//                             borderSide: BorderSide.none,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 24),
//                     ],
//                   ),
//                 ),
//               ),
//
//               // 3. Hàng nút dưới cùng: Hủy | Xác nhận góp
//               Padding(
//                 padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
//                 child: Row(
//                   children: [
//                     Expanded(
//                       child: SizedBox(
//                         height: 50,
//                         child: ElevatedButton(
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: Colors.white,
//                             foregroundColor: _navyText,
//                             elevation: 0,
//                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
//                           ),
//                           onPressed: () => Navigator.pop(context),
//                           child: const Text('Hủy', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 14),
//                     Expanded(
//                       child: SizedBox(
//                         height: 50,
//                         child: ElevatedButton(
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: _canConfirm ? _skyBlue : _disabledBtn,
//                             foregroundColor: _canConfirm ? _navyText : _mutedText,
//                             elevation: 0,
//                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
//                           ),
//                           onPressed: _canConfirm ? _confirmContribute : null,
//                           child: _isSubmitting
//                               ? const SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
//                           )
//                               : Text(
//                             'Xác nhận góp',
//                             style: TextStyle(
//                               fontSize: 15,
//                               fontWeight: FontWeight.w800,
//                               color: _canConfirm ? _navyText : _mutedText,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   BoxDecoration _cardDecoration() {
//     return BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(20),
//       boxShadow: const [BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4))],
//     );
//   }
// }


import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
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

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _chipBg = Color(0xFFE8F1FC);
  static const Color _errorRed = Color(0xFFC94A4A);
  static const Color _disabledBtn = Color(0xFFC8D2DF);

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
    setState(() {
      _amountCtrl.text = val.toInt().toString();
    });
  }

  void _showWalletPicker() {
    if (_personalWallets.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chọn nguồn tiền',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _navyText),
            ),
            const SizedBox(height: 12),
            ...List.generate(_personalWallets.length, (i) {
              final w = _personalWallets[i];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.account_balance_wallet_outlined, color: _navyText),
                ),
                title: Text(w.walletName, style: const TextStyle(fontWeight: FontWeight.w700, color: _navyText)),
                subtitle: Text('Số dư: ${CurrencyFormatter.formatVnd(w.balance)}'),
                trailing: _selectedWalletIndex == i
                    ? const Icon(Icons.check_circle, color: _skyBlue)
                    : null,
                onTap: () {
                  setState(() => _selectedWalletIndex = i);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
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

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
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
                      'Thêm tiền vào quỹ',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _cardDecoration(),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.account_balance_wallet_outlined, color: _navyText, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.group.groupName,
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        target > 0
                                            ? '${CurrencyFormatter.formatVnd(widget.currentGroupBalance)} / ${CurrencyFormatter.formatVnd(target)} · còn ${CurrencyFormatter.formatVnd(remaining)}'
                                            : 'Số dư quỹ hiện tại: ${CurrencyFormatter.formatVnd(widget.currentGroupBalance)}',
                                        style: const TextStyle(fontSize: 11.5, color: _mutedText),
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
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFE7EEF6),
                                  valueColor: const AlwaysStoppedAnimation<Color>(_skyBlue),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: _isInsufficient ? Border.all(color: _errorRed, width: 1.4) : null,
                          boxShadow: const [BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Số tiền góp', style: TextStyle(fontSize: 13.5, color: _mutedText)),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                IntrinsicWidth(
                                  child: TextField(
                                    controller: _amountCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setState(() {}),
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: _isInsufficient ? _errorRed : _navyText,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      border: InputBorder.none,
                                      hintText: '0',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'đ',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: _isInsufficient ? _errorRed : _navyText,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                            if (_isInsufficient) ...[
                              const SizedBox(height: 8),
                              const Row(
                                children: [
                                  Icon(Icons.info_outline_rounded, size: 16, color: _errorRed),
                                  SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Số dư Ví cá nhân không đủ để thực hiện đóng góp',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _errorRed),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: _quickAmounts.map((amt) {
                                final isSelected = _enteredAmount == amt;
                                final label = CurrencyFormatter.formatVnd(amt, withSymbol: false);
                                return GestureDetector(
                                  onTap: () => _selectQuickAmount(amt),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: isSelected ? _skyBlue : _chipBg,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                        color: _navyText,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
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
                          decoration: _cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Nguồn tiền', style: TextStyle(fontSize: 13.5, color: _mutedText)),
                              const SizedBox(height: 12),
                              _isLoadingWallets
                                  ? const LinearProgressIndicator(color: _skyBlue)
                                  : Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: _chipBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.account_balance_wallet_outlined,
                                      color: _navyText,
                                      size: 20,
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
                                            color: _navyText,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _selectedWallet == null
                                              ? 'Hệ thống tự động trừ ví cá nhân hoạt động'
                                              : _isInsufficient
                                              ? 'Số dư: ${CurrencyFormatter.formatVnd(_walletBalance)} · không đủ cho khoản này'
                                              : 'Số dư: ${CurrencyFormatter.formatVnd(_walletBalance)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _isInsufficient ? _errorRed : _mutedText,
                                            fontWeight: _isInsufficient ? FontWeight.w600 : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_personalWallets.length > 1)
                                    const Icon(Icons.chevron_right_rounded, color: _mutedText),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Ghi chú (không bắt buộc)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _navyText),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteCtrl,
                        decoration: InputDecoration(
                          hintText: 'Ví dụ: Góp tiền thuê homestay',
                          hintStyle: const TextStyle(color: _mutedText, fontSize: 13.5),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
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
                            backgroundColor: Colors.white,
                            foregroundColor: _navyText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Hủy', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _canConfirm ? _skyBlue : _disabledBtn,
                            foregroundColor: _canConfirm ? _navyText : _mutedText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          ),
                          onPressed: _canConfirm ? _confirmContribute : null,
                          child: _isSubmitting
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
                          )
                              : Text(
                            'Xác nhận góp',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _canConfirm ? _navyText : _mutedText,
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

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4))],
    );
  }
}