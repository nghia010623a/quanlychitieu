// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import '../../../../core/utils/currency_formatter.dart';
// import '../../data/datasources/group_remote_data_source.dart';
// import '../../data/models/group_models.dart';
// import '../widgets/keepoo_background.dart';
// import 'group_contribute_page.dart';
// import 'group_history_page.dart';
// import 'group_invite_page.dart';
// import 'group_members_page.dart';
//
// class GroupDetailPage extends StatefulWidget {
//   final FinanceGroupModel group;
//   const GroupDetailPage({super.key, required this.group});
//
//   @override
//   State<GroupDetailPage> createState() => _GroupDetailPageState();
// }
//
// class _GroupDetailPageState extends State<GroupDetailPage> {
//   final _groupDataSource = GroupRemoteDataSource();
//
//   late double _currentBalance;
//   late Future<List<GroupMemberModel>> _membersFuture;
//   late Future<List<GroupContributionModel>> _historyFuture;
//
//   static const Color _navyText = Color(0xFF182232);
//   static const Color _mutedText = Color(0xFF64748B);
//   static const Color _skyBlue = Color(0xFF8AB8EB);
//   static const Color _greenPlus = Color(0xFF2E8B57);
//
//   @override
//   void initState() {
//     super.initState();
//     _currentBalance = widget.group.balance;
//     _reloadAll();
//   }
//
//   void _reloadAll() {
//     setState(() {
//       _membersFuture = _groupDataSource.getGroupMembers(widget.group.groupId);
//       _historyFuture = _groupDataSource.getContributionHistory(widget.group.groupId);
//     });
//   }
//
//   double get _progress {
//     if (widget.group.targetAmount <= 0) return 0.0;
//     return (_currentBalance / widget.group.targetAmount).clamp(0.0, 1.0);
//   }
//
//   int get _progressPercent => (_progress * 100).round();
//
//   String get _deadlineText {
//     final date = widget.group.deadline ?? DateTime(2026, 11, 22);
//     return DateFormat('dd/MM/yyyy').format(date);
//   }
//
//   Future<void> _openContributePage() async {
//     final addedAmount = await Navigator.push<double>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupContributePage(
//           group: widget.group,
//           currentGroupBalance: _currentBalance,
//         ),
//       ),
//     );
//     if (addedAmount != null && addedAmount > 0) {
//       setState(() {
//         _currentBalance += addedAmount;
//       });
//       _reloadAll();
//     }
//   }
//
//   Future<void> _openMembersPage() async {
//     await Navigator.push(
//       context,
//       MaterialPageRoute(builder: (_) => GroupMembersPage(group: widget.group)),
//     );
//     _reloadAll();
//   }
//
//   Future<void> _openInvitePage(List<GroupMemberModel> members) async {
//     await Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupInvitePage(
//           group: widget.group,
//           existingMemberNames: members.map((m) => m.fullName).toList(),
//         ),
//       ),
//     );
//     _reloadAll();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: KeepooBackground(
//         child: SafeArea(
//           child: FutureBuilder<List<dynamic>>(
//             future: Future.wait([_membersFuture, _historyFuture]),
//             builder: (context, snapshot) {
//               final members = (snapshot.data?[0] as List<GroupMemberModel>?) ?? [];
//               final history = (snapshot.data?[1] as List<GroupContributionModel>?) ?? [];
//
//               return Column(
//                 children: [
//                   // Header
//                   Padding(
//                     padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
//                     child: Row(
//                       children: [
//                         InkWell(
//                           borderRadius: BorderRadius.circular(12),
//                           onTap: () => Navigator.pop(context),
//                           child: Container(
//                             width: 40,
//                             height: 40,
//                             decoration: BoxDecoration(
//                               color: const Color(0xFFE9F0FA),
//                               borderRadius: BorderRadius.circular(12),
//                             ),
//                             child: const Icon(Icons.arrow_back_rounded, color: _navyText, size: 20),
//                           ),
//                         ),
//                         const SizedBox(width: 14),
//                         const Text(
//                           'Chi tiết quỹ',
//                           style: TextStyle(
//                             fontSize: 21,
//                             fontWeight: FontWeight.w800,
//                             color: _navyText,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//
//                   // Nội dung cuộn dọc gồm 3 Card + 2 nút điều hướng phụ
//                   Expanded(
//                     child: ListView(
//                       padding: const EdgeInsets.symmetric(horizontal: 20),
//                       children: [
//                         // CARD 1: Thông tin quỹ & Tiến độ
//                         Container(
//                           padding: const EdgeInsets.all(20),
//                           decoration: _cardDecoration(),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 widget.group.groupName,
//                                 style: const TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.w800,
//                                   color: _navyText,
//                                 ),
//                               ),
//                               const SizedBox(height: 6),
//                               const Text(
//                                 'Số tiền đã góp',
//                                 style: TextStyle(fontSize: 13, color: _mutedText),
//                               ),
//                               const SizedBox(height: 6),
//                               _buildVndText(
//                                 _currentBalance,
//                                 fontSize: 28,
//                                 fontWeight: FontWeight.w800,
//                                 color: _navyText,
//                               ),
//                               const SizedBox(height: 12),
//                               Row(
//                                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                                 children: [
//                                   _buildGoalText(widget.group.targetAmount),
//                                   Text(
//                                     '$_progressPercent%',
//                                     style: const TextStyle(
//                                       fontSize: 13.5,
//                                       fontWeight: FontWeight.w800,
//                                       color: _navyText,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                               const SizedBox(height: 8),
//                               ClipRRect(
//                                 borderRadius: BorderRadius.circular(6),
//                                 child: LinearProgressIndicator(
//                                   value: _progress,
//                                   minHeight: 6,
//                                   backgroundColor: const Color(0xFFE7EEF6),
//                                   valueColor: const AlwaysStoppedAnimation<Color>(_skyBlue),
//                                 ),
//                               ),
//                               const SizedBox(height: 12),
//                               Text(
//                                 '${widget.group.categoryName} · Hạn góp: $_deadlineText',
//                                 style: const TextStyle(fontSize: 12.5, color: _mutedText),
//                               ),
//                             ],
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // CARD 2: Thành viên
//                         Container(
//                           padding: const EdgeInsets.all(20),
//                           decoration: _cardDecoration(),
//                           child: Column(
//                             children: [
//                               Row(
//                                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                                 children: [
//                                   const Text(
//                                     'Thành viên',
//                                     style: TextStyle(
//                                       fontSize: 16,
//                                       fontWeight: FontWeight.w800,
//                                       color: _navyText,
//                                     ),
//                                   ),
//                                   Text(
//                                     '${members.length} người',
//                                     style: const TextStyle(fontSize: 13, color: _mutedText),
//                                   ),
//                                 ],
//                               ),
//                               const SizedBox(height: 16),
//                               Row(
//                                 mainAxisAlignment: MainAxisAlignment.spaceAround,
//                                 children: members.take(3).map((m) {
//                                   return Expanded(
//                                     child: Column(
//                                       children: [
//                                         const Icon(Icons.person, size: 34, color: Color(0xFF1F2937)),
//                                         const SizedBox(height: 6),
//                                         Text(
//                                           m.fullName,
//                                           maxLines: 1,
//                                           overflow: TextOverflow.ellipsis,
//                                           style: const TextStyle(
//                                             fontSize: 13,
//                                             fontWeight: FontWeight.w700,
//                                             color: _navyText,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 4),
//                                         _buildVndText(
//                                           m.contributedAmount,
//                                           fontSize: 12,
//                                           fontWeight: FontWeight.w500,
//                                           color: _mutedText,
//                                         ),
//                                       ],
//                                     ),
//                                   );
//                                 }).toList(),
//                               ),
//                             ],
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // CARD 3: Hoạt động gần đây
//                         Container(
//                           padding: const EdgeInsets.all(20),
//                           decoration: _cardDecoration(),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               const Text(
//                                 'Hoạt động gần đây',
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   fontWeight: FontWeight.w800,
//                                   color: _navyText,
//                                 ),
//                               ),
//                               const SizedBox(height: 14),
//                               if (history.isEmpty)
//                                 const Text(
//                                   'Chưa có hoạt động đóng góp nào',
//                                   style: TextStyle(color: _mutedText, fontSize: 13),
//                                 )
//                               else
//                                 ...history.take(2).map((item) => Padding(
//                                   padding: const EdgeInsets.only(bottom: 12),
//                                   child: _buildActivityRow(item),
//                                 )),
//                             ],
//                           ),
//                         ),
//
//                         const SizedBox(height: 16),
//
//                         // 2 Nút thẻ trắng ngang hàng: "Lịch sử góp tiền" & "Thành viên"
//                         Row(
//                           children: [
//                             Expanded(
//                               child: _buildQuickActionTile(
//                                 icon: Icons.account_balance_wallet_outlined,
//                                 label: 'Lịch sử góp tiền',
//                                 onTap: () {
//                                   Navigator.push(
//                                     context,
//                                     MaterialPageRoute(
//                                       builder: (_) => GroupHistoryPage(
//                                         group: widget.group,
//                                         onAddMoneyTap: _openContributePage,
//                                       ),
//                                     ),
//                                   );
//                                 },
//                               ),
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: _buildQuickActionTile(
//                                 icon: Icons.people_outline_rounded,
//                                 label: 'Thành viên',
//                                 onTap: _openMembersPage,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 20),
//                       ],
//                     ),
//                   ),
//
//                   // 2 Nút hành động cố định ở đáy: "Thêm tiền" & "Mời thành viên"
//                   Padding(
//                     padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: SizedBox(
//                             height: 50,
//                             child: ElevatedButton(
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor: _skyBlue,
//                                 foregroundColor: _navyText,
//                                 elevation: 0,
//                                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
//                               ),
//                               onPressed: _openContributePage,
//                               child: const Text(
//                                 'Thêm tiền',
//                                 style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
//                               ),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 14),
//                         Expanded(
//                           child: SizedBox(
//                             height: 50,
//                             child: ElevatedButton(
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor: Colors.white,
//                                 foregroundColor: _navyText,
//                                 elevation: 0,
//                                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
//                               ),
//                               onPressed: () => _openInvitePage(members),
//                               child: const Text(
//                                 'Mời thành viên',
//                                 style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               );
//             },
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
//   Widget _buildActivityRow(GroupContributionModel item) {
//     final subtitle = (item.description != null && item.description!.isNotEmpty)
//         ? item.description!
//         : '${DateFormat('dd/MM/yyyy').format(item.transactionTime)} · Thành công';
//
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 '${item.contributorName} đã góp tiền',
//                 style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _navyText),
//               ),
//               const SizedBox(height: 3),
//               Text(
//                 subtitle,
//                 style: const TextStyle(fontSize: 12, color: _mutedText),
//               ),
//             ],
//           ),
//         ),
//         _buildVndText(
//           item.amount,
//           fontSize: 13.5,
//           fontWeight: FontWeight.w700,
//           color: _greenPlus,
//           prefix: '+',
//         ),
//       ],
//     );
//   }
//
//   Widget _buildQuickActionTile({
//     required IconData icon,
//     required String label,
//     required VoidCallback onTap,
//   }) {
//     return InkWell(
//       borderRadius: BorderRadius.circular(16),
//       onTap: onTap,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//         decoration: _cardDecoration(),
//         child: Row(
//           children: [
//             Icon(icon, color: _skyBlue, size: 20),
//             const SizedBox(width: 8),
//             Expanded(
//               child: Text(
//                 label,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _navyText),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildGoalText(double targetAmount) {
//     final formattedNumber = CurrencyFormatter.formatVnd(targetAmount).replaceAll(' đ', '');
//     return RichText(
//       text: TextSpan(
//         style: const TextStyle(fontSize: 13, color: _mutedText),
//         children: [
//           TextSpan(text: 'Mục tiêu $formattedNumber '),
//           const TextSpan(
//             text: 'đ',
//             style: TextStyle(decoration: TextDecoration.underline),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildVndText(
//       double amount, {
//         required double fontSize,
//         required FontWeight fontWeight,
//         required Color color,
//         String prefix = '',
//       }) {
//     final formattedNumber = CurrencyFormatter.formatVnd(amount).replaceAll(' đ', '');
//     return RichText(
//       text: TextSpan(
//         style: TextStyle(fontSize: fontSize, fontWeight: fontWeight, color: color),
//         children: [
//           TextSpan(text: '$prefix$formattedNumber '),
//           TextSpan(
//             text: 'đ',
//             style: TextStyle(
//               fontSize: fontSize * 0.85,
//               fontWeight: fontWeight,
//               decoration: TextDecoration.underline,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/keepoo_background.dart';
import 'group_contribute_page.dart';
import 'group_history_page.dart';
import 'group_invite_page.dart';
import 'group_members_page.dart';

class GroupDetailPage extends StatefulWidget {
  final FinanceGroupModel group;
  final GroupRemoteDataSource? groupDataSource;
  final FriendRemoteDataSource? friendDataSource;

  const GroupDetailPage({
    super.key,
    required this.group,
    this.groupDataSource,
    this.friendDataSource,
  });

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  late final GroupRemoteDataSource _groupDataSource;
  late final FriendRemoteDataSource _friendDataSource;

  late FinanceGroupModel _group;
  late Future<List<dynamic>> _detailFuture;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _greenPlus = Color(0xFF2E8B57);

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _group = widget.group;
    _reloadAll();
  }

  void _reloadAll() {
    setState(() {
      _detailFuture = Future.wait([
        _groupDataSource.getGroupDetail(_group.groupId),
        _groupDataSource.getGroupMembers(_group.groupId),
        _groupDataSource.getContributionHistory(_group.groupId),
      ]);
    });
  }

  Future<void> _openContributePage() async {
    final addedAmount = await Navigator.push<double>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupContributePage(
          group: _group,
          currentGroupBalance: _group.balance,
          groupDataSource: _groupDataSource,
        ),
      ),
    );
    if (addedAmount != null && addedAmount > 0) {
      _reloadAll();
    }
  }

  Future<void> _openMembersPage() async {
    final leftGroup = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupMembersPage(
          group: _group,
          groupDataSource: _groupDataSource,
          friendDataSource: _friendDataSource,
        ),
      ),
    );
    if (leftGroup == true && mounted) {
      Navigator.pop(context, true);
      return;
    }
    _reloadAll();
  }

  Future<void> _openInvitePage(GroupMemberListModel memberData) async {
    final unavailableIds = <int>{
      ...memberData.members.map((m) => m.userId),
      ...memberData.pendingInvites.map((m) => m.userId),
    };
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupInvitePage(
          group: _group,
          unavailableUserIds: unavailableIds,
          groupDataSource: _groupDataSource,
          friendDataSource: _friendDataSource,
        ),
      ),
    );
    _reloadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final errMsg = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Không thể tải chi tiết quỹ';
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errMsg, style: const TextStyle(color: _mutedText)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _reloadAll, child: const Text('Thử lại')),
                    ],
                  ),
                );
              }

              if (snapshot.hasData) {
                _group = snapshot.data![0] as FinanceGroupModel;
              }
              final memberData = snapshot.data?[1] as GroupMemberListModel?;
              final members = memberData?.members ?? _group.members;
              final history = (snapshot.data?[2] as List<GroupContributionModel>?) ?? [];
              final canInvite = _group.myRole == 'OWNER' || _group.myRole == 'MANAGER';

              // Tính tổng đóng góp theo từng userId từ lịch sử
              final Map<int, double> contributedByUser = {};
              for (final tx in history) {
                contributedByUser[tx.userId] = (contributedByUser[tx.userId] ?? 0) + tx.amount;
              }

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
                          'Chi tiết quỹ',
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
                    child: RefreshIndicator(
                      onRefresh: () async => _reloadAll(),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: _cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _group.groupName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: _navyText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Số dư quỹ hiện tại',
                                  style: TextStyle(fontSize: 13, color: _mutedText),
                                ),
                                const SizedBox(height: 6),
                                _buildVndText(
                                  _group.balance,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: _navyText,
                                ),
                                if (_group.targetAmount > 0) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildGoalText(_group.targetAmount),
                                      Text(
                                        '${_group.progressPercent}%',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: _navyText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: _group.progress,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFE7EEF6),
                                      valueColor: const AlwaysStoppedAnimation<Color>(_skyBlue),
                                    ),
                                  ),
                                ],
                                if (_group.purpose != null && _group.purpose!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    _group.purpose!,
                                    style: const TextStyle(fontSize: 12.5, color: _mutedText),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: _cardDecoration(),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Thành viên',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: _navyText,
                                      ),
                                    ),
                                    Text(
                                      '${members.length} người',
                                      style: const TextStyle(fontSize: 13, color: _mutedText),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: members.take(3).map((m) {
                                    final totalContributed = contributedByUser[m.userId] ?? 0.0;
                                    return Expanded(
                                      child: Column(
                                        children: [
                                          const Icon(Icons.person, size: 34, color: Color(0xFF1F2937)),
                                          const SizedBox(height: 6),
                                          Text(
                                            m.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: _navyText,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          _buildVndText(
                                            totalContributed,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: _mutedText,
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: _cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Hoạt động gần đây',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _navyText,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (history.isEmpty)
                                  const Text(
                                    'Chưa có hoạt động đóng góp nào',
                                    style: TextStyle(color: _mutedText, fontSize: 13),
                                  )
                                else
                                  ...history.take(2).map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildActivityRow(item),
                                  )),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: _buildQuickActionTile(
                                  icon: Icons.account_balance_wallet_outlined,
                                  label: 'Lịch sử góp tiền',
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => GroupHistoryPage(
                                          group: _group,
                                          groupDataSource: _groupDataSource,
                                          onAddMoneyTap: _openContributePage,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildQuickActionTile(
                                  icon: Icons.people_outline_rounded,
                                  label: 'Thành viên',
                                  onTap: _openMembersPage,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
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
                                backgroundColor: _skyBlue,
                                foregroundColor: _navyText,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                              ),
                              onPressed: _openContributePage,
                              child: const Text(
                                'Thêm tiền',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
                              ),
                            ),
                          ),
                        ),
                        if (canInvite && memberData != null) ...[
                          const SizedBox(width: 14),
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
                                onPressed: () => _openInvitePage(memberData),
                                child: const Text(
                                  'Mời thành viên',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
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

  Widget _buildActivityRow(GroupContributionModel item) {
    final subtitle = (item.description != null && item.description!.isNotEmpty)
        ? item.description!
        : '${DateFormat('dd/MM/yyyy').format(item.transactionTime)} · Thành công';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.contributorName} đã góp tiền',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _navyText),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: _mutedText),
              ),
            ],
          ),
        ),
        _buildVndText(
          item.amount,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: _greenPlus,
          prefix: '+',
        ),
      ],
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Icon(icon, color: _skyBlue, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _navyText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalText(double targetAmount) {
    final formattedNumber = CurrencyFormatter.formatVnd(targetAmount, withSymbol: false);
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 13, color: _mutedText),
        children: [
          TextSpan(text: 'Mục tiêu $formattedNumber '),
          const TextSpan(
            text: 'đ',
            style: TextStyle(decoration: TextDecoration.underline),
          ),
        ],
      ),
    );
  }

  Widget _buildVndText(
      double amount, {
        required double fontSize,
        required FontWeight fontWeight,
        required Color color,
        String prefix = '',
      }) {
    final formattedNumber = CurrencyFormatter.formatVnd(amount, withSymbol: false);
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: fontSize, fontWeight: fontWeight, color: color),
        children: [
          TextSpan(text: '$prefix$formattedNumber '),
          TextSpan(
            text: 'đ',
            style: TextStyle(
              fontSize: fontSize * 0.85,
              fontWeight: fontWeight,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}