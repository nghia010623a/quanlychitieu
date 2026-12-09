// import 'dart:async';
// import 'package:flutter/material.dart';
// import '../../../../core/network/api_client.dart';
// import '../../../../core/theme/app_colors.dart';
// import '../../data/datasources/friend_remote_data_source.dart';
// import '../../data/models/friend_models.dart';
// import '../widgets/group_member_avatar.dart';
// import '../widgets/group_top_bar.dart';
// import '../widgets/keepoo_background.dart';
//
// class _RecentSearchItem {
//   final String phone;
//   final String subtitle;
//
//   const _RecentSearchItem({required this.phone, required this.subtitle});
// }
//
// class AddFriendPage extends StatefulWidget {
//   const AddFriendPage({super.key, this.friendDataSource});
//
//   final FriendRemoteDataSource? friendDataSource;
//
//   @override
//   State<AddFriendPage> createState() => _AddFriendPageState();
// }
//
// class _AddFriendPageState extends State<AddFriendPage> {
//   late final FriendRemoteDataSource _friendDataSource;
//   final _searchCtrl = TextEditingController();
//   Timer? _debounce;
//
//   static final List<_RecentSearchItem> _recentSearches = [];
//   static const Color _successGreen = Color(0xFF159A62);
//   static const Color _successGreenSoft = Color(0xFFDDF5E9);
//
//   FriendUserModel? _foundUser;
//   bool _isSearching = false;
//   bool _isSending = false;
//   bool _showSuccessBanner = false;
//
//   String get _normalizedQuery => _searchCtrl.text.replaceAll(RegExp(r'\s+'), '');
//
//   BoxDecoration _cardDecoration() {
//     return BoxDecoration(
//       color: AppColors.white,
//       borderRadius: BorderRadius.circular(20),
//       boxShadow: const [
//         BoxShadow(
//           color: Color(0x0A1E293B),
//           blurRadius: 16,
//           offset: Offset(0, 4),
//         ),
//       ],
//     );
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
//   }
//
//   void _onSearchChanged(String value) {
//     _debounce?.cancel();
//     final cleanPhone = value.replaceAll(RegExp(r'\s+'), '');
//
//     if (cleanPhone.isEmpty) {
//       setState(() {
//         _showSuccessBanner = false;
//         _foundUser = null;
//         _isSearching = false;
//       });
//       return;
//     }
//
//     if (cleanPhone.length < 9) {
//       setState(() {
//         _showSuccessBanner = false;
//         _foundUser = null;
//       });
//       return;
//     }
//
//     _debounce = Timer(const Duration(milliseconds: 350), () => _performSearch(cleanPhone));
//   }
//
//   Future<void> _performSearch(String cleanPhone) async {
//     setState(() {
//       _isSearching = true;
//       _showSuccessBanner = false;
//     });
//     try {
//       final results = await _friendDataSource.searchByPhone(cleanPhone);
//       if (!mounted) return;
//       final matched = results.isNotEmpty ? results.first : null;
//       setState(() {
//         _foundUser = matched;
//       });
//       _saveRecentSearch(cleanPhone, matched?.fullName ?? 'Không có kết quả');
//     } catch (e) {
//       if (!mounted) return;
//       final msg = e is ApiException ? e.message : 'Lỗi tìm kiếm người dùng';
//       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
//     } finally {
//       if (mounted) setState(() => _isSearching = false);
//     }
//   }
//
//   void _saveRecentSearch(String phone, String subtitle) {
//     _recentSearches.removeWhere((item) => item.phone == phone);
//     _recentSearches.insert(0, _RecentSearchItem(phone: phone, subtitle: subtitle));
//     if (_recentSearches.length > 5) {
//       _recentSearches.removeLast();
//     }
//   }
//
//   void _fillRecentSearch(String phone) {
//     _searchCtrl.text = phone;
//     _searchCtrl.selection = TextSelection.fromPosition(
//       TextPosition(offset: _searchCtrl.text.length),
//     );
//     _performSearch(phone.replaceAll(RegExp(r'\s+'), ''));
//   }
//
//   Future<void> _sendFriendRequest() async {
//     final target = _foundUser;
//     if (target == null || _isSending) return;
//     setState(() => _isSending = true);
//     try {
//       await _friendDataSource.sendRequest(target.userId);
//       if (!mounted) return;
//       setState(() {
//         _foundUser = FriendUserModel(
//           userId: target.userId,
//           fullName: target.fullName,
//           nickname: target.nickname,
//           email: target.email,
//           phone: target.phone,
//           relationStatus: 'SENT',
//         );
//       });
//       _triggerSuccessToast();
//     } catch (e) {
//       if (!mounted) return;
//       final msg = e is ApiException ? e.message : 'Không thể gửi lời mời kết bạn';
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
//       );
//     } finally {
//       if (mounted) setState(() => _isSending = false);
//     }
//   }
//
//   void _triggerSuccessToast() {
//     setState(() => _showSuccessBanner = true);
//     Future.delayed(const Duration(seconds: 3), () {
//       if (mounted) {
//         setState(() => _showSuccessBanner = false);
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _debounce?.cancel();
//     _searchCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final hasQuery = _normalizedQuery.isNotEmpty;
//
//     return Scaffold(
//       body: KeepooBackground(
//         child: SafeArea(
//           child: Stack(
//             children: [
//               Column(
//                 children: [
//                   const GroupTopBar(title: 'Thêm bạn bè'),
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     child: TextField(
//                       controller: _searchCtrl,
//                       keyboardType: TextInputType.phone,
//                       textInputAction: TextInputAction.search,
//                       onChanged: _onSearchChanged,
//                       onSubmitted: (v) => _performSearch(v.replaceAll(RegExp(r'\s+'), '')),
//                       style: const TextStyle(
//                         fontSize: 14.5,
//                         fontWeight: FontWeight.w600,
//                         color: AppColors.navy,
//                       ),
//                       decoration: InputDecoration(
//                         hintText: 'Nhập số điện thoại để tìm bạn',
//                         hintStyle: const TextStyle(
//                           color: AppColors.muted,
//                           fontSize: 14,
//                           fontWeight: FontWeight.normal,
//                         ),
//                         prefixIcon: const Icon(
//                           Icons.search_rounded,
//                           color: AppColors.muted,
//                           size: 20,
//                         ),
//                         suffixIcon: hasQuery
//                             ? IconButton(
//                           icon: const Icon(
//                             Icons.close_rounded,
//                             color: AppColors.muted,
//                             size: 18,
//                           ),
//                           onPressed: () {
//                             _searchCtrl.clear();
//                             _onSearchChanged('');
//                           },
//                         )
//                             : null,
//                         filled: true,
//                         fillColor: AppColors.white,
//                         contentPadding: const EdgeInsets.symmetric(vertical: 14),
//                         border: OutlineInputBorder(
//                           borderRadius: BorderRadius.circular(18),
//                           borderSide: BorderSide.none,
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 18),
//                   Expanded(
//                     child: SingleChildScrollView(
//                       padding: const EdgeInsets.symmetric(horizontal: 20),
//                       child: hasQuery
//                           ? _buildSearchResultSection()
//                           : _buildDefaultDiscoverySection(),
//                     ),
//                   ),
//                 ],
//               ),
//               if (_showSuccessBanner)
//                 Positioned(
//                   left: 24,
//                   right: 24,
//                   bottom: 24,
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
//                     decoration: BoxDecoration(
//                       color: _successGreenSoft,
//                       borderRadius: BorderRadius.circular(16),
//                       boxShadow: const [
//                         BoxShadow(color: Color(0x141E293B), blurRadius: 12, offset: Offset(0, 4)),
//                       ],
//                     ),
//                     child: const Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.check_rounded, color: _successGreen, size: 20),
//                         SizedBox(width: 8),
//                         Text(
//                           'Đã gửi lời mời kết bạn thành công',
//                           style: TextStyle(
//                             fontSize: 13.5,
//                             fontWeight: FontWeight.w700,
//                             color: _successGreen,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildDefaultDiscoverySection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         if (_recentSearches.isNotEmpty) ...[
//           const Text(
//             'Tìm gần đây',
//             style: TextStyle(
//               fontSize: 14.5,
//               fontWeight: FontWeight.w800,
//               color: AppColors.navy,
//             ),
//           ),
//           const SizedBox(height: 10),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
//             decoration: _cardDecoration(),
//             child: Column(
//               children: List.generate(_recentSearches.length, (i) {
//                 final item = _recentSearches[i];
//                 return Column(
//                   children: [
//                     if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
//                     InkWell(
//                       onTap: () => _fillRecentSearch(item.phone),
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 12),
//                         child: Row(
//                           children: [
//                             Container(
//                               width: 38,
//                               height: 38,
//                               decoration: BoxDecoration(
//                                 color: AppColors.primarySoft,
//                                 borderRadius: BorderRadius.circular(12),
//                               ),
//                               child: const Icon(
//                                 Icons.access_time_rounded,
//                                 color: AppColors.muted,
//                                 size: 19,
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     item.phone,
//                                     style: const TextStyle(
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.w800,
//                                       color: AppColors.navy,
//                                     ),
//                                   ),
//                                   const SizedBox(height: 2),
//                                   Text(
//                                     item.subtitle,
//                                     style: const TextStyle(
//                                       fontSize: 12,
//                                       color: AppColors.muted,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const Icon(
//                               Icons.chevron_right_rounded,
//                               color: AppColors.muted,
//                               size: 20,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 );
//               }),
//             ),
//           ),
//           const SizedBox(height: 14),
//         ],
//         const SizedBox(height: 14),
//         _buildPrivacyHint(),
//         const SizedBox(height: 24),
//       ],
//     );
//   }
//
//   Widget _buildSearchResultSection() {
//     if (_isSearching) {
//       return const Padding(
//         padding: EdgeInsets.symmetric(vertical: 40),
//         child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
//       );
//     }
//
//     String buttonText = 'Gửi lời mời kết bạn';
//     bool canSend = true;
//     if (_foundUser != null) {
//       switch (_foundUser!.relationStatus) {
//         case 'FRIEND':
//           buttonText = 'Đã là bạn bè';
//           canSend = false;
//           break;
//         case 'SENT':
//           buttonText = 'Đã gửi lời mời';
//           canSend = false;
//           break;
//         case 'RECEIVED':
//           buttonText = 'Người này đã gửi lời mời cho bạn';
//           canSend = false;
//           break;
//       }
//     }
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Kết quả tìm kiếm',
//           style: TextStyle(
//             fontSize: 14.5,
//             fontWeight: FontWeight.w800,
//             color: AppColors.navy,
//           ),
//         ),
//         const SizedBox(height: 12),
//         if (_foundUser == null)
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.all(24),
//             decoration: _cardDecoration(),
//             child: Column(
//               children: [
//                 const Icon(Icons.search_off_rounded, size: 36, color: AppColors.muted),
//                 const SizedBox(height: 8),
//                 Text(
//                   _normalizedQuery.length < 9
//                       ? 'Nhập đầy đủ số điện thoại (ít nhất 9 số)'
//                       : 'Không tìm thấy người dùng với số điện thoại này',
//                   textAlign: TextAlign.center,
//                   style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
//                 ),
//               ],
//             ),
//           )
//         else
//           Container(
//             padding: const EdgeInsets.all(18),
//             decoration: _cardDecoration(),
//             child: Column(
//               children: [
//                 Row(
//                   children: [
//                     GroupMemberAvatar(fullName: _foundUser!.fullName, size: 46),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             _foundUser!.fullName,
//                             style: const TextStyle(
//                               fontSize: 15.5,
//                               fontWeight: FontWeight.w800,
//                               color: AppColors.navy,
//                             ),
//                           ),
//                           const SizedBox(height: 3),
//                           Text(
//                             _foundUser!.phone,
//                             style: const TextStyle(fontSize: 13, color: AppColors.muted),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 SizedBox(
//                   width: double.infinity,
//                   height: 46,
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor:
//                       !canSend ? AppColors.disabledSurface : AppColors.primary,
//                       foregroundColor: !canSend ? AppColors.muted : AppColors.navy,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
//                     ),
//                     onPressed: (!canSend || _isSending) ? null : _sendFriendRequest,
//                     child: _isSending
//                         ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 2,
//                         color: AppColors.navy,
//                       ),
//                     )
//                         : Text(
//                       buttonText,
//                       style: TextStyle(
//                         fontSize: 14.5,
//                         fontWeight: FontWeight.w800,
//                         color: !canSend ? AppColors.muted : AppColors.navy,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         const SizedBox(height: 14),
//         _buildPrivacyHint(),
//       ],
//     );
//   }
//
//   Widget _buildPrivacyHint() {
//     return const Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Icon(Icons.info_outline_rounded, size: 16, color: AppColors.muted),
//         SizedBox(width: 6),
//         Expanded(
//           child: Text(
//             'Kết nối chỉ được tạo sau khi người nhận đồng ý.',
//             style: TextStyle(fontSize: 12, color: AppColors.muted),
//           ),
//         ),
//       ],
//     );
//   }
// }



import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/keepoo_background.dart';

class _RecentSearchItem {
  final String query;
  final String subtitle;

  const _RecentSearchItem({required this.query, required this.subtitle});
}

class AddFriendPage extends StatefulWidget {
  const AddFriendPage({super.key, this.friendDataSource});

  final FriendRemoteDataSource? friendDataSource;

  @override
  State<AddFriendPage> createState() => _AddFriendPageState();
}

class _AddFriendPageState extends State<AddFriendPage> {
  late final FriendRemoteDataSource _friendDataSource;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static final List<_RecentSearchItem> _recentSearches = [];
  static const Color _successGreen = Color(0xFF159A62);
  static const Color _successGreenSoft = Color(0xFFDDF5E9);

  FriendUserModel? _foundUser;
  bool _isSearching = false;
  bool _isSending = false;
  bool _showSuccessBanner = false;

  String get _normalizedQuery => _searchCtrl.text.trim();

  bool _isValidQuery(String query) {
    final compactPhone = query.replaceAll(RegExp(r'\s+'), '');
    final isPhone = RegExp(r'^\d{9,11}$').hasMatch(compactPhone);
    final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(query);
    return isPhone || isEmail;
  }

  String _formatSearchKeyword(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains('@')) return trimmed;
    return trimmed.replaceAll(RegExp(r'\s+'), '');
  }

  String _userSubtitle(FriendUserModel user) {
    final phone = user.phone.trim();
    final email = user.email.trim();
    if (phone.isNotEmpty && phone != '090•• ••• 000') {
      return phone;
    }
    if (email.isNotEmpty) {
      return email;
    }
    return phone;
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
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
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final cleanQuery = _formatSearchKeyword(value);

    if (cleanQuery.isEmpty) {
      setState(() {
        _showSuccessBanner = false;
        _foundUser = null;
        _isSearching = false;
      });
      return;
    }

    if (!_isValidQuery(cleanQuery)) {
      setState(() {
        _showSuccessBanner = false;
        _foundUser = null;
      });
      return;
    }

    _debounce = Timer(
      const Duration(milliseconds: 350),
          () => _performSearch(cleanQuery),
    );
  }

  Future<void> _performSearch(String keyword) async {
    final cleanKeyword = _formatSearchKeyword(keyword);
    if (cleanKeyword.isEmpty) return;

    setState(() {
      _isSearching = true;
      _showSuccessBanner = false;
    });
    try {
      final results = await _friendDataSource.searchUsers(cleanKeyword);
      if (!mounted) return;
      final matched = results.isNotEmpty ? results.first : null;
      setState(() {
        _foundUser = matched;
      });
      _saveRecentSearch(cleanKeyword, matched?.fullName ?? 'Không có kết quả');
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Lỗi tìm kiếm người dùng';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _saveRecentSearch(String query, String subtitle) {
    _recentSearches.removeWhere(
          (item) => item.query.toLowerCase() == query.toLowerCase(),
    );
    _recentSearches.insert(0, _RecentSearchItem(query: query, subtitle: subtitle));
    if (_recentSearches.length > 5) {
      _recentSearches.removeLast();
    }
  }

  void _fillRecentSearch(String query) {
    _searchCtrl.text = query;
    _searchCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: _searchCtrl.text.length),
    );
    _performSearch(query);
  }

  Future<void> _sendFriendRequest() async {
    final target = _foundUser;
    if (target == null || _isSending) return;
    setState(() => _isSending = true);
    try {
      await _friendDataSource.sendRequest(target.userId);
      if (!mounted) return;
      setState(() {
        _foundUser = FriendUserModel(
          userId: target.userId,
          fullName: target.fullName,
          nickname: target.nickname,
          email: target.email,
          phone: target.phone,
          relationStatus: 'SENT',
        );
      });
      _triggerSuccessToast();
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Không thể gửi lời mời kết bạn';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _triggerSuccessToast() {
    setState(() => _showSuccessBanner = true);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showSuccessBanner = false);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _normalizedQuery.isNotEmpty;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  const GroupTopBar(title: 'Thêm bạn bè'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchCtrl,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      onSubmitted: (v) {
                        _debounce?.cancel();
                        _performSearch(v);
                      },
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Nhập số điện thoại hoặc email',
                        hintStyle: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.muted,
                          size: 20,
                        ),
                        suffixIcon: hasQuery
                            ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.muted,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                            : null,
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: hasQuery
                          ? _buildSearchResultSection()
                          : _buildDefaultDiscoverySection(),
                    ),
                  ),
                ],
              ),
              if (_showSuccessBanner)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: _successGreenSoft,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x141E293B),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_rounded, color: _successGreen, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Đã gửi lời mời kết bạn thành công',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _successGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultDiscoverySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_recentSearches.isNotEmpty) ...[
          const Text(
            'Tìm gần đây',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: _cardDecoration(),
            child: Column(
              children: List.generate(_recentSearches.length, (i) {
                final item = _recentSearches[i];
                return Column(
                  children: [
                    if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
                    InkWell(
                      onTap: () => _fillRecentSearch(item.query),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.access_time_rounded,
                                color: AppColors.muted,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.query,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.subtitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 14),
        _buildPrivacyHint(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSearchResultSection() {
    if (_isSearching) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final cleanQuery = _formatSearchKeyword(_normalizedQuery);
    final isValid = _isValidQuery(cleanQuery);

    String buttonText = 'Gửi lời mời kết bạn';
    bool canSend = true;
    if (_foundUser != null) {
      switch (_foundUser!.relationStatus) {
        case 'FRIEND':
          buttonText = 'Đã là bạn bè';
          canSend = false;
          break;
        case 'SENT':
          buttonText = 'Đã gửi lời mời';
          canSend = false;
          break;
        case 'RECEIVED':
          buttonText = 'Người này đã gửi lời mời cho bạn';
          canSend = false;
          break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kết quả tìm kiếm',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        if (_foundUser == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                const Icon(Icons.search_off_rounded, size: 36, color: AppColors.muted),
                const SizedBox(height: 8),
                Text(
                  !isValid
                      ? 'Nhập đầy đủ số điện thoại (9–11 số) hoặc email hợp lệ'
                      : 'Không tìm thấy người dùng với thông tin này',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                Row(
                  children: [
                    GroupMemberAvatar(fullName: _foundUser!.fullName, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _foundUser!.fullName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _userSubtitle(_foundUser!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      !canSend ? AppColors.disabledSurface : AppColors.primary,
                      foregroundColor: !canSend ? AppColors.muted : AppColors.navy,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(23),
                      ),
                    ),
                    onPressed: (!canSend || _isSending) ? null : _sendFriendRequest,
                    child: _isSending
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.navy,
                      ),
                    )
                        : Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: !canSend ? AppColors.muted : AppColors.navy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        _buildPrivacyHint(),
      ],
    );
  }

  Widget _buildPrivacyHint() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: AppColors.muted),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'Kết nối chỉ được tạo sau khi người nhận đồng ý.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}