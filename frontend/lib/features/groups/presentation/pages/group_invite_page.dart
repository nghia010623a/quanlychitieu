// import 'package:flutter/material.dart';
// import '../../data/datasources/group_remote_data_source.dart';
// import '../../data/models/group_models.dart';
// import '../widgets/keepoo_background.dart';
//
// class GroupInvitePage extends StatefulWidget {
//   final FinanceGroupModel group;
//   final List<String> existingMemberNames;
//
//   const GroupInvitePage({
//     super.key,
//     required this.group,
//     this.existingMemberNames = const ['Minh Anh'],
//   });
//
//   @override
//   State<GroupInvitePage> createState() => _GroupInvitePageState();
// }
//
// class _GroupInvitePageState extends State<GroupInvitePage> {
//   final _groupDataSource = GroupRemoteDataSource();
//   final _searchCtrl = TextEditingController();
//
//   // Danh sách bạn bè mẫu khớp với Figma UI-06.7
//   final List<PendingInviteModel> _friends = const [
//     PendingInviteModel(id: '1', fullName: 'Phạm Thu Hà', phone: '091•• ••• 678', invitedTime: ''),
//     PendingInviteModel(id: '2', fullName: 'Lê Quốc Anh', phone: '098•• ••• 214', invitedTime: ''),
//     PendingInviteModel(id: '3', fullName: 'Vũ Bảo Ngọc', phone: '035•• ••• 902', invitedTime: ''),
//     PendingInviteModel(id: '4', fullName: 'Đỗ Gia Hân', phone: '077•• ••• 345', invitedTime: ''),
//     PendingInviteModel(id: '5', fullName: 'Minh Anh', phone: '090•• ••• 561', invitedTime: ''),
//   ];
//
//   final Set<String> _selectedIds = {'1', '3'}; // Mặc định chọn 2 người giống Figma
//   bool _isSending = false;
//
//   static const Color _navyText = Color(0xFF182232);
//   static const Color _mutedText = Color(0xFF64748B);
//   static const Color _skyBlue = Color(0xFF8AB8EB);
//   static const Color _disabledBtn = Color(0xFFC8D2DF);
//
//   bool _isAlreadyMember(String fullName) {
//     return widget.existingMemberNames.contains(fullName);
//   }
//
//   Future<void> _sendInvites() async {
//     if (_selectedIds.isEmpty || _isSending) return;
//     setState(() => _isSending = true);
//     try {
//       final selectedFriends = _friends.where((f) => _selectedIds.contains(f.id)).toList();
//       await _groupDataSource.inviteMultipleFriends(widget.group.groupId, selectedFriends);
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Đã gửi lời mời cho ${selectedFriends.length} bạn bè!')),
//         );
//         Navigator.pop(context, true);
//       }
//     } finally {
//       if (mounted) setState(() => _isSending = false);
//     }
//   }
//
//   @override
//   void dispose() {
//     _searchCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final keyword = _searchCtrl.text.trim().toLowerCase();
//     final filteredFriends = _friends
//         .where((f) => f.fullName.toLowerCase().contains(keyword))
//         .toList();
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
//                       'Mời bạn bè vào quỹ',
//                       style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
//                     ),
//                   ],
//                 ),
//               ),
//
//               // 2. Ô tìm kiếm "Tìm bạn bè theo tên"
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 20),
//                 child: TextField(
//                   controller: _searchCtrl,
//                   onChanged: (_) => setState(() {}),
//                   decoration: InputDecoration(
//                     hintText: 'Tìm bạn bè theo tên',
//                     hintStyle: const TextStyle(color: _mutedText, fontSize: 14),
//                     prefixIcon: const Icon(Icons.search_rounded, color: _mutedText, size: 20),
//                     filled: true,
//                     fillColor: Colors.white,
//                     contentPadding: const EdgeInsets.symmetric(vertical: 14),
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(18),
//                       borderSide: BorderSide.none,
//                     ),
//                   ),
//                 ),
//               ),
//
//               const SizedBox(height: 18),
//
//               // 3. Tiêu đề "Bạn bè của bạn" | "Đã chọn X"
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 20),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     const Text(
//                       'Bạn bè của bạn',
//                       style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
//                     ),
//                     Text(
//                       'Đã chọn ${_selectedIds.length}',
//                       style: const TextStyle(fontSize: 13, color: _mutedText),
//                     ),
//                   ],
//                 ),
//               ),
//
//               const SizedBox(height: 12),
//
//               // 4. Card danh sách bạn bè
//               Expanded(
//                 child: SingleChildScrollView(
//                   padding: const EdgeInsets.symmetric(horizontal: 20),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       borderRadius: BorderRadius.circular(20),
//                       boxShadow: const [
//                         BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4)),
//                       ],
//                     ),
//                     child: Column(
//                       children: List.generate(filteredFriends.length, (i) {
//                         final f = filteredFriends[i];
//                         final inGroup = _isAlreadyMember(f.fullName);
//                         final isSelected = _selectedIds.contains(f.id);
//
//                         return Column(
//                           children: [
//                             if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
//                             InkWell(
//                               onTap: inGroup
//                                   ? null
//                                   : () {
//                                 setState(() {
//                                   if (isSelected) {
//                                     _selectedIds.remove(f.id);
//                                   } else {
//                                     _selectedIds.add(f.id);
//                                   }
//                                 });
//                               },
//                               child: Padding(
//                                 padding: const EdgeInsets.symmetric(vertical: 12),
//                                 child: Row(
//                                   children: [
//                                     Icon(
//                                       Icons.person,
//                                       size: 38,
//                                       color: inGroup ? const Color(0xFF94A3B8) : const Color(0xFF262626),
//                                     ),
//                                     const SizedBox(width: 12),
//                                     Expanded(
//                                       child: Column(
//                                         crossAxisAlignment: CrossAxisAlignment.start,
//                                         children: [
//                                           Text(
//                                             f.fullName,
//                                             style: TextStyle(
//                                               fontSize: 14.5,
//                                               fontWeight: FontWeight.w800,
//                                               color: inGroup ? _mutedText : _navyText,
//                                             ),
//                                           ),
//                                           const SizedBox(height: 3),
//                                           Text(
//                                             f.phone,
//                                             style: TextStyle(
//                                               fontSize: 12.5,
//                                               color: inGroup ? const Color(0xFF94A3B8) : _mutedText,
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                     if (inGroup)
//                                       Container(
//                                         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//                                         decoration: BoxDecoration(
//                                           color: const Color(0xFFF1F5F9),
//                                           borderRadius: BorderRadius.circular(12),
//                                         ),
//                                         child: const Text(
//                                           'Đã trong nhóm',
//                                           style: TextStyle(
//                                             fontSize: 11.5,
//                                             color: _mutedText,
//                                             fontWeight: FontWeight.w600,
//                                           ),
//                                         ),
//                                       )
//                                     else
//                                       Container(
//                                         width: 24,
//                                         height: 24,
//                                         decoration: BoxDecoration(
//                                           shape: BoxShape.circle,
//                                           color: isSelected ? _skyBlue : Colors.transparent,
//                                           border: Border.all(
//                                             color: isSelected ? _skyBlue : const Color(0xFFCBD5E1),
//                                             width: 1.6,
//                                           ),
//                                         ),
//                                         child: isSelected
//                                             ? const Icon(Icons.check_rounded, size: 15, color: _navyText)
//                                             : null,
//                                       ),
//                                   ],
//                                 ),
//                               ),
//                             ),
//                           ],
//                         );
//                       }),
//                     ),
//                   ),
//                 ),
//               ),
//
//               // 5. Nút cố định dưới đáy: "Gửi lời mời (2)"
//               Padding(
//                 padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
//                 child: SizedBox(
//                   width: double.infinity,
//                   height: 50,
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: _selectedIds.isNotEmpty ? _skyBlue : _disabledBtn,
//                       foregroundColor: _selectedIds.isNotEmpty ? _navyText : _mutedText,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
//                     ),
//                     onPressed: _selectedIds.isNotEmpty ? _sendInvites : null,
//                     child: _isSending
//                         ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
//                     )
//                         : Text(
//                       'Gửi lời mời (${_selectedIds.length})',
//                       style: TextStyle(
//                         fontSize: 15,
//                         fontWeight: FontWeight.w800,
//                         color: _selectedIds.isNotEmpty ? _navyText : _mutedText,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../../data/models/group_models.dart';
import '../widgets/keepoo_background.dart';

class GroupInvitePage extends StatefulWidget {
  final FinanceGroupModel group;
  final Set<int> unavailableUserIds;
  final GroupRemoteDataSource? groupDataSource;
  final FriendRemoteDataSource? friendDataSource;

  const GroupInvitePage({
    super.key,
    required this.group,
    this.unavailableUserIds = const {},
    this.groupDataSource,
    this.friendDataSource,
  });

  @override
  State<GroupInvitePage> createState() => _GroupInvitePageState();
}

class _GroupInvitePageState extends State<GroupInvitePage> {
  late final GroupRemoteDataSource _groupDataSource;
  late final FriendRemoteDataSource _friendDataSource;
  final _searchCtrl = TextEditingController();

  late Future<List<FriendUserModel>> _friendsFuture;
  final Set<int> _selectedIds = {};
  bool _isSending = false;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _disabledBtn = Color(0xFFC8D2DF);

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _friendsFuture = _friendDataSource.getFriends();
  }

  bool _isAlreadyInOrInvited(int userId) {
    return widget.unavailableUserIds.contains(userId);
  }

  Future<void> _sendInvites() async {
    if (_selectedIds.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      await _groupDataSource.inviteMembers(widget.group.groupId, _selectedIds.toList());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã gửi lời mời cho ${_selectedIds.length} bạn bè!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        final msg = e is ApiException ? e.message : 'Không thể gửi lời mời';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyword = _searchCtrl.text.trim().toLowerCase();

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<FriendUserModel>>(
            future: _friendsFuture,
            builder: (context, snapshot) {
              final allFriends = snapshot.data ?? [];
              final filteredFriends = allFriends
                  .where((f) =>
              f.fullName.toLowerCase().contains(keyword) ||
                  f.phone.contains(keyword))
                  .toList();

              return Column(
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
                          'Mời bạn bè vào quỹ',
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Tìm bạn bè theo tên hoặc SĐT',
                        hintStyle: const TextStyle(color: _mutedText, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: _mutedText, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Bạn bè của bạn',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
                        ),
                        Text(
                          'Đã chọn ${_selectedIds.length}',
                          style: const TextStyle(fontSize: 13, color: _mutedText),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator(color: _skyBlue))
                        : filteredFriends.isEmpty
                        ? const Center(
                      child: Text(
                        'Chưa có bạn bè phù hợp để mời',
                        style: TextStyle(color: _mutedText, fontSize: 13.5),
                      ),
                    )
                        : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4)),
                          ],
                        ),
                        child: Column(
                          children: List.generate(filteredFriends.length, (i) {
                            final f = filteredFriends[i];
                            final inGroup = _isAlreadyInOrInvited(f.userId);
                            final isSelected = _selectedIds.contains(f.userId);

                            return Column(
                              children: [
                                if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
                                InkWell(
                                  onTap: inGroup
                                      ? null
                                      : () {
                                    setState(() {
                                      if (isSelected) {
                                        _selectedIds.remove(f.userId);
                                      } else {
                                        _selectedIds.add(f.userId);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 38,
                                          color: inGroup
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF262626),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                f.fullName,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: inGroup ? _mutedText : _navyText,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                f.phone.isNotEmpty ? f.phone : '@${f.nickname}',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: inGroup
                                                      ? const Color(0xFF94A3B8)
                                                      : _mutedText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (inGroup)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'Đã mời / Trong quỹ',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: _mutedText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          )
                                        else
                                          Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected ? _skyBlue : Colors.transparent,
                                              border: Border.all(
                                                color: isSelected ? _skyBlue : const Color(0xFFCBD5E1),
                                                width: 1.6,
                                              ),
                                            ),
                                            child: isSelected
                                                ? const Icon(Icons.check_rounded, size: 15, color: _navyText)
                                                : null,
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
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedIds.isNotEmpty ? _skyBlue : _disabledBtn,
                          foregroundColor: _selectedIds.isNotEmpty ? _navyText : _mutedText,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        onPressed: _selectedIds.isNotEmpty ? _sendInvites : null,
                        child: _isSending
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
                        )
                            : Text(
                          'Gửi lời mời (${_selectedIds.length})',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _selectedIds.isNotEmpty ? _navyText : _mutedText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}