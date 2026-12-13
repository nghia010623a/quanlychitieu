// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import '../../../../core/network/api_client.dart';
// import '../../../../core/theme/app_colors.dart';
// import '../../../../core/utils/currency_formatter.dart';
// import '../../data/datasources/friend_remote_data_source.dart';
// import '../../data/datasources/group_remote_data_source.dart';
// import '../../data/models/group_models.dart';
// import '../widgets/group_member_avatar.dart';
// import '../widgets/group_top_bar.dart';
// import '../widgets/group_vnd_text.dart';
// import '../widgets/keepoo_background.dart';
// import 'group_contribute_page.dart';
// import 'group_edit_page.dart';
// import 'group_history_page.dart';
// import 'group_invite_page.dart';
// import 'group_members_page.dart';
//
// /// Màu nền dùng cho lớp mờ dần phía dưới (khớp KeepooBackground).
// const Color _kFadeColor = Color(0xFFF5F7FD);
//
// class GroupDetailPage extends StatefulWidget {
//   final FinanceGroupModel group;
//   final GroupRemoteDataSource? groupDataSource;
//   final FriendRemoteDataSource? friendDataSource;
//
//   const GroupDetailPage({
//     super.key,
//     required this.group,
//     this.groupDataSource,
//     this.friendDataSource,
//   });
//
//   @override
//   State<GroupDetailPage> createState() => _GroupDetailPageState();
// }
//
// class _GroupDetailPageState extends State<GroupDetailPage> {
//   late final GroupRemoteDataSource _groupDataSource;
//   late final FriendRemoteDataSource _friendDataSource;
//
//   late FinanceGroupModel _group;
//   late Future<List<dynamic>> _detailFuture;
//
//   static const Color _blue = Color(0xFF3E8EF7);
//   static const Color _successGreen = Color(0xFF159A62);
//   static const Color _successGreenSoft = Color(0xFFDDF5E9);
//   static const double _cardRadius = 24;
//
//   @override
//   void initState() {
//     super.initState();
//     _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
//     _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
//     _group = widget.group;
//     _reloadAll();
//   }
//
//   void _reloadAll() {
//     setState(() {
//       _detailFuture = Future.wait([
//         _groupDataSource.getGroupDetail(_group.groupId),
//         _groupDataSource.getGroupMembers(_group.groupId),
//         _groupDataSource.getContributionHistory(_group.groupId),
//       ]);
//     });
//   }
//
//   String _roleLabel(String role) {
//     switch (role) {
//       case 'OWNER':
//         return 'Trưởng quỹ';
//       case 'MANAGER':
//         return 'Quản lý';
//       default:
//         return 'Thành viên';
//     }
//   }
//
//   ({Color bg, Color fg}) _roleColors(String role) {
//     switch (role) {
//       case 'OWNER':
//         return (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7E22CE));
//       case 'MANAGER':
//         return (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0369A1));
//       default:
//         return (bg: const Color(0xFFF1F5F9), fg: const Color(0xFF475569));
//     }
//   }
//
//   _CategoryStyle _categoryOf(FinanceGroupModel group) {
//     final text = '${group.groupName} ${group.purpose ?? ''}'.toLowerCase();
//     if (text.contains('du lịch') || text.contains('đà lạt') || text.contains('đi chơi')) {
//       return _CategoryStyle.travel;
//     }
//     if (text.contains('ăn') || text.contains('tiệc') || text.contains('nhậu')) {
//       return _CategoryStyle.food;
//     }
//     if (text.contains('trọ') || text.contains('nhà') || text.contains('điện')) {
//       return _CategoryStyle.rent;
//     }
//     if (text.contains('gia đình')) {
//       return _CategoryStyle.family;
//     }
//     return _CategoryStyle.general;
//   }
//
//   BoxDecoration _cardDecoration() {
//     return BoxDecoration(
//       color: AppColors.white,
//       borderRadius: BorderRadius.circular(_cardRadius),
//       border: Border.all(color: const Color(0xFFE8EFF8), width: 1.2),
//       boxShadow: const [
//         BoxShadow(
//           color: Color(0x0F1E293B),
//           blurRadius: 20,
//           offset: Offset(0, 8),
//         ),
//       ],
//     );
//   }
//
//   Future<void> _openContributePage() async {
//     final addedAmount = await Navigator.push<double>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupContributePage(
//           group: _group,
//           currentGroupBalance: _group.balance,
//           groupDataSource: _groupDataSource,
//         ),
//       ),
//     );
//     if (addedAmount != null && addedAmount > 0) {
//       _reloadAll();
//     }
//   }
//
//   Future<void> _openMembersPage() async {
//     final leftGroup = await Navigator.push<bool>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupMembersPage(
//           group: _group,
//           groupDataSource: _groupDataSource,
//           friendDataSource: _friendDataSource,
//         ),
//       ),
//     );
//     if (leftGroup == true && mounted) {
//       Navigator.pop(context, true);
//       return;
//     }
//     _reloadAll();
//   }
//
//   Future<void> _openEditGroupPage() async {
//     final updated = await Navigator.push<FinanceGroupModel>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupEditPage(
//           group: _group,
//           groupDataSource: _groupDataSource,
//         ),
//       ),
//     );
//     if (updated != null && mounted) {
//       setState(() {
//         _group = updated;
//       });
//       _reloadAll();
//     }
//   }
//
//   Future<void> _openInvitePage(GroupMemberListModel memberData) async {
//     final unavailableIds = <int>{
//       ...memberData.members.map((m) => m.userId),
//       ...memberData.pendingInvites.map((m) => m.userId),
//     };
//     await Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupInvitePage(
//           group: _group,
//           unavailableUserIds: unavailableIds,
//           groupDataSource: _groupDataSource,
//           friendDataSource: _friendDataSource,
//         ),
//       ),
//     );
//     _reloadAll();
//   }
//
//   void _openHistoryPage() {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (_) => GroupHistoryPage(
//           group: _group,
//           groupDataSource: _groupDataSource,
//           onAddMoneyTap: _openContributePage,
//         ),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: KeepooBackground(
//         child: SafeArea(
//           child: FutureBuilder<List<dynamic>>(
//             future: _detailFuture,
//             builder: (context, snapshot) {
//               if (snapshot.hasError) {
//                 final errMsg = snapshot.error is ApiException
//                     ? (snapshot.error as ApiException).message
//                     : 'Không thể tải chi tiết quỹ';
//                 return Center(
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Text(errMsg, style: const TextStyle(color: AppColors.muted)),
//                       const SizedBox(height: 12),
//                       ElevatedButton(onPressed: _reloadAll, child: const Text('Thử lại')),
//                     ],
//                   ),
//                 );
//               }
//
//               if (snapshot.hasData) {
//                 _group = snapshot.data![0] as FinanceGroupModel;
//               }
//               final memberData = snapshot.data?[1] as GroupMemberListModel?;
//               final members = memberData?.members ?? _group.members;
//               final history = (snapshot.data?[2] as List<GroupContributionModel>?) ?? [];
//               final isOwner = _group.myRole == 'OWNER';
//               final canInvite = isOwner || _group.myRole == 'MANAGER';
//
//               final Map<int, double> contributedByUser = {};
//               for (final tx in history) {
//                 contributedByUser[tx.userId] = (contributedByUser[tx.userId] ?? 0) + tx.amount;
//               }
//
//               return Column(
//                 children: [
//                   GroupTopBar(
//                     title: 'Chi tiết quỹ',
//                     trailing: (isOwner || (canInvite && memberData != null))
//                         ? Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         if (isOwner)
//                           GroupSquareIconButton(
//                             icon: Icons.edit_outlined,
//                             onTap: _openEditGroupPage,
//                           ),
//                         if (isOwner && canInvite && memberData != null)
//                           const SizedBox(width: 8),
//                         if (canInvite && memberData != null)
//                           GroupSquareIconButton(
//                             icon: Icons.person_add_alt_1_rounded,
//                             onTap: () => _openInvitePage(memberData),
//                           ),
//                       ],
//                     )
//                         : null,
//                   ),
//                   Expanded(
//                     child: Stack(
//                       children: [
//                         RefreshIndicator(
//                           onRefresh: () async => _reloadAll(),
//                           child: ListView(
//                             physics: const AlwaysScrollableScrollPhysics(),
//                             padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
//                             children: [
//                               _buildHeroBalanceCard(members, history, contributedByUser),
//                               const SizedBox(height: 16),
//                               _buildMembersCard(members, contributedByUser),
//                               const SizedBox(height: 16),
//                               _buildRecentActivityCard(history),
//                             ],
//                           ),
//                         ),
//                         Positioned(
//                           left: 0,
//                           right: 0,
//                           bottom: 0,
//                           child: Container(
//                             padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 begin: Alignment.topCenter,
//                                 end: Alignment.bottomCenter,
//                                 colors: [
//                                   _kFadeColor.withValues(alpha: 0),
//                                   _kFadeColor.withValues(alpha: 0.92),
//                                   _kFadeColor,
//                                 ],
//                                 stops: const [0, 0.5, 1],
//                               ),
//                             ),
//                             child: _buildContributeButton(),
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
//   // ---------------------------------------------------------------------------
//   // Nút "Thêm tiền vào quỹ"
//   // ---------------------------------------------------------------------------
//   Widget _buildContributeButton() {
//     return Container(
//       width: double.infinity,
//       height: 54,
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           begin: Alignment.centerLeft,
//           end: Alignment.centerRight,
//           colors: [Color(0xFF63ADFA), Color(0xFF3E8EF7)],
//         ),
//         borderRadius: BorderRadius.circular(27),
//         boxShadow: const [
//           BoxShadow(
//             color: Color(0x403E8EF7),
//             blurRadius: 16,
//             offset: Offset(0, 7),
//           ),
//         ],
//       ),
//       child: ElevatedButton.icon(
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//           foregroundColor: AppColors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
//         ),
//         onPressed: _openContributePage,
//         icon: const Icon(Icons.add_circle_rounded, size: 22, color: AppColors.white),
//         label: const Text(
//           'Thêm tiền vào quỹ',
//           style: TextStyle(
//             fontSize: 16,
//             fontWeight: FontWeight.w800,
//             color: AppColors.white,
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ---------------------------------------------------------------------------
//   // Thẻ tổng quan quỹ
//   // ---------------------------------------------------------------------------
//   Widget _buildHeroBalanceCard(
//       List<GroupMemberModel> members,
//       List<GroupContributionModel> history,
//       Map<int, double> contributedByUser,
//       ) {
//     final totalContributed = contributedByUser.values.fold<double>(0, (a, b) => a + b);
//     final cat = _categoryOf(_group);
//     final role = _roleColors(_group.myRole);
//     final purpose = _group.purpose?.trim() ?? '';
//     final subtitle = purpose.isNotEmpty ? purpose : cat.label;
//     final hasTarget = _group.targetAmount > 0;
//
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [AppColors.white, Color(0xFFEEF5FF)],
//         ),
//         borderRadius: BorderRadius.circular(_cardRadius),
//         border: Border.all(color: const Color(0xFFDCE8F8), width: 1.2),
//         boxShadow: const [
//           BoxShadow(
//             color: Color(0x101E293B),
//             blurRadius: 20,
//             offset: Offset(0, 8),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Hàng đầu: icon danh mục + tên + vai trò
//           Row(
//             children: [
//               _CategoryTile(style: cat, size: 52),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       _group.groupName,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.w800,
//                         color: AppColors.navy,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       subtitle,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 12.5,
//                         fontWeight: FontWeight.w500,
//                         color: AppColors.muted,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 8),
//               _buildChip(_roleLabel(_group.myRole), bg: role.bg, fg: role.fg),
//             ],
//           ),
//
//           const SizedBox(height: 22),
//
//           const Text(
//             'Số dư quỹ hiện tại',
//             style: TextStyle(
//               fontSize: 13,
//               fontWeight: FontWeight.w600,
//               color: AppColors.muted,
//             ),
//           ),
//           const SizedBox(height: 4),
//           GroupVndText(
//             amount: _group.balance,
//             fontSize: 32,
//             fontWeight: FontWeight.w800,
//             color: AppColors.navy,
//           ),
//
//           // Tiến độ mục tiêu hoặc tỷ lệ đóng góp
//           if (hasTarget) ...[
//             const SizedBox(height: 16),
//             ClipRRect(
//               borderRadius: BorderRadius.circular(99),
//               child: Container(
//                 height: 8,
//                 width: double.infinity,
//                 color: const Color(0xFFE8EEF6),
//                 alignment: Alignment.centerLeft,
//                 child: FractionallySizedBox(
//                   widthFactor: _group.progress.clamp(0.0, 1.0).toDouble(),
//                   child: Container(
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(99),
//                       gradient: const LinearGradient(
//                         colors: [Color(0xFF4CA8FF), Color(0xFF8B65F6)],
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 8),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   '${_group.progressPercent}% hoàn thành',
//                   style: const TextStyle(
//                     fontSize: 12.5,
//                     fontWeight: FontWeight.w800,
//                     color: _blue,
//                   ),
//                 ),
//                 _buildGoalText(_group.targetAmount),
//               ],
//             ),
//           ] else if (totalContributed > 0 && members.isNotEmpty) ...[
//             const SizedBox(height: 16),
//             ClipRRect(
//               borderRadius: BorderRadius.circular(99),
//               child: SizedBox(
//                 height: 8,
//                 child: Row(
//                   children: List.generate(members.length, (i) {
//                     final amount = contributedByUser[members[i].userId] ?? 0;
//                     if (amount <= 0) return const SizedBox.shrink();
//                     final flex = ((amount / totalContributed) * 1000).round().clamp(1, 1000);
//                     return Expanded(
//                       flex: flex,
//                       child: Container(
//                         margin: const EdgeInsets.only(right: 2),
//                         color: GroupMemberAvatar.palette[i % GroupMemberAvatar.palette.length],
//                       ),
//                     );
//                   }),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 8),
//             const Text(
//               'Tỷ lệ đóng góp của các thành viên',
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w500,
//                 color: AppColors.muted,
//               ),
//             ),
//           ],
//
//           const SizedBox(height: 18),
//
//           // Thống kê nhanh
//           Row(
//             children: [
//               Expanded(
//                 child: _buildStatBox(
//                   icon: Icons.groups_rounded,
//                   iconColor: const Color(0xFF7C5CF0),
//                   iconBg: const Color(0xFFF1ECFF),
//                   value: '${members.length}',
//                   label: 'Thành viên',
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildStatBox(
//                   icon: Icons.receipt_long_rounded,
//                   iconColor: _successGreen,
//                   iconBg: _successGreenSoft,
//                   value: '${history.length}',
//                   label: 'Lượt đóng góp',
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildStatBox({
//     required IconData icon,
//     required Color iconColor,
//     required Color iconBg,
//     required String value,
//     required String label,
//   }) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
//       decoration: BoxDecoration(
//         color: AppColors.white.withValues(alpha: 0.92),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: const Color(0xFFE3ECF8)),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 34,
//             height: 34,
//             decoration: BoxDecoration(
//               color: iconBg,
//               borderRadius: BorderRadius.circular(11),
//             ),
//             child: Icon(icon, size: 19, color: iconColor),
//           ),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   value,
//                   style: const TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.w800,
//                     color: AppColors.navy,
//                   ),
//                 ),
//                 Text(
//                   label,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: const TextStyle(
//                     fontSize: 11.5,
//                     fontWeight: FontWeight.w500,
//                     color: AppColors.muted,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ---------------------------------------------------------------------------
//   // Thẻ đóng góp thành viên (dạng danh sách + tỷ lệ %)
//   // ---------------------------------------------------------------------------
//   Widget _buildMembersCard(
//       List<GroupMemberModel> members,
//       Map<int, double> contributedByUser,
//       ) {
//     final total = contributedByUser.values.fold<double>(0, (a, b) => a + b);
//     const maxShown = 4;
//     final shown = members.take(maxShown).toList();
//     final hiddenCount = members.length - shown.length;
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(18),
//       decoration: _cardDecoration(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildCardHeader(
//             icon: Icons.groups_rounded,
//             iconColor: const Color(0xFF7C5CF0),
//             iconBg: const Color(0xFFF1ECFF),
//             title: 'Đóng góp thành viên',
//             linkText: '${members.length} người',
//             onLinkTap: _openMembersPage,
//           ),
//           const SizedBox(height: 16),
//           if (shown.isEmpty)
//             const Padding(
//               padding: EdgeInsets.symmetric(vertical: 8),
//               child: Text(
//                 'Chưa có thành viên nào',
//                 style: TextStyle(color: AppColors.muted, fontSize: 13),
//               ),
//             )
//           else
//             ...List.generate(shown.length, (i) {
//               final m = shown[i];
//               final amount = contributedByUser[m.userId] ?? 0.0;
//               final share = total > 0 ? (amount / total).clamp(0.0, 1.0).toDouble() : 0.0;
//               final color = GroupMemberAvatar.palette[i % GroupMemberAvatar.palette.length];
//               final pct = (share * 100).round();
//
//               return Padding(
//                 padding: EdgeInsets.only(bottom: i == shown.length - 1 ? 0 : 16),
//                 child: Row(
//                   children: [
//                     GroupMemberAvatar(fullName: m.fullName, size: 42, color: color),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: Text(
//                                   m.fullName,
//                                   maxLines: 1,
//                                   overflow: TextOverflow.ellipsis,
//                                   style: const TextStyle(
//                                     fontSize: 14,
//                                     fontWeight: FontWeight.w700,
//                                     color: AppColors.navy,
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 8),
//                               GroupVndText(
//                                 amount: amount,
//                                 fontSize: 13.5,
//                                 fontWeight: FontWeight.w800,
//                                 color: AppColors.navy,
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 7),
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: ClipRRect(
//                                   borderRadius: BorderRadius.circular(99),
//                                   child: Container(
//                                     height: 6,
//                                     color: const Color(0xFFE8EEF6),
//                                     alignment: Alignment.centerLeft,
//                                     child: FractionallySizedBox(
//                                       widthFactor: share,
//                                       child: Container(
//                                         decoration: BoxDecoration(
//                                           color: color,
//                                           borderRadius: BorderRadius.circular(99),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 10),
//                               SizedBox(
//                                 width: 34,
//                                 child: Text(
//                                   '$pct%',
//                                   textAlign: TextAlign.right,
//                                   style: const TextStyle(
//                                     fontSize: 12,
//                                     fontWeight: FontWeight.w700,
//                                     color: AppColors.muted,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             }),
//           if (hiddenCount > 0) ...[
//             const SizedBox(height: 14),
//             InkWell(
//               onTap: _openMembersPage,
//               borderRadius: BorderRadius.circular(14),
//               child: Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.symmetric(vertical: 11),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF6F9FD),
//                   borderRadius: BorderRadius.circular(14),
//                 ),
//                 alignment: Alignment.center,
//                 child: Text(
//                   'Xem thêm $hiddenCount thành viên',
//                   style: const TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w700,
//                     color: _blue,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }
//
//   // ---------------------------------------------------------------------------
//   // Thẻ hoạt động gần đây
//   // ---------------------------------------------------------------------------
//   Widget _buildRecentActivityCard(List<GroupContributionModel> history) {
//     final shown = history.take(3).toList();
//
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(18),
//       decoration: _cardDecoration(),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildCardHeader(
//             icon: Icons.history_rounded,
//             iconColor: _blue,
//             iconBg: const Color(0xFFE6F0FE),
//             title: 'Hoạt động gần đây',
//             linkText: 'Lịch sử',
//             onLinkTap: _openHistoryPage,
//           ),
//           const SizedBox(height: 14),
//           if (shown.isEmpty)
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(vertical: 22),
//               decoration: BoxDecoration(
//                 color: const Color(0xFFF6F9FD),
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: const Column(
//                 children: [
//                   Icon(Icons.inbox_rounded, size: 28, color: Color(0xFF94A3B8)),
//                   SizedBox(height: 8),
//                   Text(
//                     'Chưa có hoạt động đóng góp nào',
//                     style: TextStyle(
//                       color: AppColors.muted,
//                       fontSize: 13,
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ],
//               ),
//             )
//           else
//             ...List.generate(shown.length, (i) {
//               return Column(
//                 children: [
//                   if (i > 0) const Divider(height: 22, color: Color(0xFFEEF2F6)),
//                   _buildActivityRow(shown[i]),
//                 ],
//               );
//             }),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildActivityRow(GroupContributionModel item) {
//     final timeStr = DateFormat('dd/MM · HH:mm').format(item.transactionTime);
//     final desc = item.description?.trim() ?? '';
//     final hasCustomNote = desc.isNotEmpty && !desc.startsWith('Đóng góp vào quỹ');
//     final subtitle = hasCustomNote ? '$timeStr · $desc' : timeStr;
//
//     return Row(
//       children: [
//         Container(
//           width: 44,
//           height: 44,
//           decoration: BoxDecoration(
//             color: _successGreenSoft,
//             borderRadius: BorderRadius.circular(14),
//           ),
//           child: const Icon(Icons.arrow_downward_rounded, color: _successGreen, size: 22),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 item.contributorName,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(
//                   fontSize: 14.5,
//                   fontWeight: FontWeight.w700,
//                   color: AppColors.navy,
//                 ),
//               ),
//               const SizedBox(height: 3),
//               Text(
//                 subtitle,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(fontSize: 12, color: AppColors.muted),
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 8),
//         GroupVndText(
//           amount: item.amount,
//           fontSize: 14.5,
//           fontWeight: FontWeight.w800,
//           color: _successGreen,
//           prefix: '+',
//         ),
//       ],
//     );
//   }
//
//   // ---------------------------------------------------------------------------
//   // Thành phần dùng chung
//   // ---------------------------------------------------------------------------
//   Widget _buildCardHeader({
//     required IconData icon,
//     required Color iconColor,
//     required Color iconBg,
//     required String title,
//     required String linkText,
//     required VoidCallback onLinkTap,
//   }) {
//     return Row(
//       children: [
//         Container(
//           width: 34,
//           height: 34,
//           decoration: BoxDecoration(
//             color: iconBg,
//             borderRadius: BorderRadius.circular(11),
//           ),
//           child: Icon(icon, size: 19, color: iconColor),
//         ),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Text(
//             title,
//             style: const TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.w800,
//               color: AppColors.navy,
//             ),
//           ),
//         ),
//         InkWell(
//           onTap: onLinkTap,
//           borderRadius: BorderRadius.circular(14),
//           child: Container(
//             padding: const EdgeInsets.only(left: 11, right: 5, top: 5, bottom: 5),
//             decoration: BoxDecoration(
//               color: const Color(0xFFEFF5FF),
//               borderRadius: BorderRadius.circular(14),
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text(
//                   linkText,
//                   style: const TextStyle(
//                     fontSize: 12.5,
//                     fontWeight: FontWeight.w700,
//                     color: _blue,
//                   ),
//                 ),
//                 const Icon(Icons.chevron_right_rounded, size: 18, color: _blue),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildChip(String label, {required Color bg, required Color fg}) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Text(
//         label,
//         maxLines: 1,
//         style: TextStyle(
//           fontSize: 11.5,
//           fontWeight: FontWeight.w700,
//           color: fg,
//         ),
//       ),
//     );
//   }
//
//   Widget _buildGoalText(double targetAmount) {
//     final formattedNumber = CurrencyFormatter.formatVnd(targetAmount, withSymbol: false);
//     return RichText(
//       text: TextSpan(
//         style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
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
// }
//
// // ============================================================================
// // DANH MỤC QUỸ: icon + màu thống nhất với màn hình danh sách quỹ
// // ============================================================================
//
// class _CategoryStyle {
//   const _CategoryStyle({
//     required this.label,
//     required this.icon,
//     required this.gradient,
//   });
//
//   final String label;
//   final IconData icon;
//   final List<Color> gradient;
//
//   static const travel = _CategoryStyle(
//     label: 'Du lịch',
//     icon: Icons.flight_takeoff_rounded,
//     gradient: [Color(0xFF7DC4FF), Color(0xFF3E8EF7)],
//   );
//   static const food = _CategoryStyle(
//     label: 'Ăn uống',
//     icon: Icons.restaurant_rounded,
//     gradient: [Color(0xFFFFB86B), Color(0xFFF97316)],
//   );
//   static const rent = _CategoryStyle(
//     label: 'Phòng trọ',
//     icon: Icons.home_rounded,
//     gradient: [Color(0xFF6EE7B7), Color(0xFF10B981)],
//   );
//   static const family = _CategoryStyle(
//     label: 'Gia đình',
//     icon: Icons.favorite_rounded,
//     gradient: [Color(0xFFFDA4AF), Color(0xFFF43F5E)],
//   );
//   static const general = _CategoryStyle(
//     label: 'Quỹ chung',
//     icon: Icons.savings_rounded,
//     gradient: [Color(0xFFC4A1FF), Color(0xFF8B65F6)],
//   );
// }
//
// class _CategoryTile extends StatelessWidget {
//   const _CategoryTile({required this.style, required this.size});
//
//   final _CategoryStyle style;
//   final double size;
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: size,
//       height: size,
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: style.gradient,
//         ),
//         borderRadius: BorderRadius.circular(size * 0.32),
//         boxShadow: [
//           BoxShadow(
//             color: style.gradient.last.withValues(alpha: 0.28),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Icon(style.icon, color: AppColors.white, size: size * 0.5),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_category.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/group_vnd_text.dart';
import '../widgets/keepoo_background.dart';
import 'group_contribute_page.dart';
import 'group_edit_page.dart';
import 'group_history_page.dart';
import 'group_invite_page.dart';
import 'group_members_page.dart';

/// Màu nền dùng cho lớp mờ dần phía dưới (khớp KeepooBackground).
const Color _kFadeColor = Color(0xFFF5F7FD);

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

  static const Color _blue = Color(0xFF3E8EF7);
  static const Color _successGreen = Color(0xFF159A62);
  static const Color _successGreenSoft = Color(0xFFDDF5E9);
  static const double _cardRadius = 24;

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

  String _roleLabel(String role) {
    switch (role) {
      case 'OWNER':
        return 'Trưởng quỹ';
      case 'MANAGER':
        return 'Quản lý';
      default:
        return 'Thành viên';
    }
  }

  ({Color bg, Color fg}) _roleColors(String role) {
    switch (role) {
      case 'OWNER':
        return (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7E22CE));
      case 'MANAGER':
        return (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0369A1));
      default:
        return (bg: const Color(0xFFF1F5F9), fg: const Color(0xFF475569));
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(_cardRadius),
      border: Border.all(color: const Color(0xFFE8EFF8), width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F1E293B),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    );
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

  Future<void> _requestWithdrawal() async {
    final amount = TextEditingController();
    final bank = TextEditingController();
    final account = TextEditingController();
    final owner = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yêu cầu rút quỹ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Số dư hiện tại: ${CurrencyFormatter.formatVnd(_group.balance)}',
                style: const TextStyle(color: AppColors.slate),
              ),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền muốn rút',
                ),
              ),
              TextField(
                controller: bank,
                decoration: const InputDecoration(labelText: 'Ngân hàng'),
              ),
              TextField(
                controller: account,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số tài khoản'),
              ),
              TextField(
                controller: owner,
                decoration: const InputDecoration(
                  labelText: 'Tên chủ tài khoản',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gửi admin'),
          ),
        ],
      ),
    );
    if (result == true) {
      try {
        await _groupDataSource.requestWithdrawal(
          _group.groupId,
          amount: double.parse(amount.text.replaceAll(RegExp(r'[^0-9.]'), '')),
          bankName: bank.text.trim(),
          accountNumber: account.text.trim(),
          accountName: owner.text.trim(),
        );
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Đã gửi yêu cầu, chờ admin chuyển khoản và phê duyệt.',
              ),
            ),
          );
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.danger,
            ),
          );
      }
    }
    amount.dispose();
    bank.dispose();
    account.dispose();
    owner.dispose();
  }

  Future<void> _openEditGroupPage() async {
    final updated = await Navigator.push<FinanceGroupModel>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            GroupEditPage(group: _group, groupDataSource: _groupDataSource),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _group = updated;
      });
      _reloadAll();
    }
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

  void _openHistoryPage() {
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
                      Text(
                        errMsg,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _reloadAll,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                );
              }

              if (snapshot.hasData) {
                _group = snapshot.data![0] as FinanceGroupModel;
              }
              final memberData = snapshot.data?[1] as GroupMemberListModel?;
              final members = memberData?.members ?? _group.members;
              final history =
                  (snapshot.data?[2] as List<GroupContributionModel>?) ?? [];
              final isOwner = _group.myRole == 'OWNER';
              final canInvite = isOwner || _group.myRole == 'MANAGER';

              final Map<int, double> contributedByUser = {};
              for (final tx in history) {
                contributedByUser[tx.userId] =
                    (contributedByUser[tx.userId] ?? 0) + tx.amount;
              }

              return Column(
                children: [
                  GroupTopBar(
                    title: 'Chi tiết quỹ',
                    trailing: (isOwner || (canInvite && memberData != null))
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isOwner)
                                GroupSquareIconButton(
                                  icon: Icons.edit_outlined,
                                  onTap: _openEditGroupPage,
                                ),
                              if (isOwner && canInvite && memberData != null)
                                const SizedBox(width: 8),
                              if (canInvite && memberData != null)
                                GroupSquareIconButton(
                                  icon: Icons.person_add_alt_1_rounded,
                                  onTap: () => _openInvitePage(memberData),
                                ),
                            ],
                          )
                        : null,
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        RefreshIndicator(
                          onRefresh: () async => _reloadAll(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                            children: [
                              _buildHeroBalanceCard(
                                members,
                                history,
                                contributedByUser,
                              ),
                              const SizedBox(height: 16),
                              _buildMembersCard(members, contributedByUser),
                              const SizedBox(height: 16),
                              _buildRecentActivityCard(history, members),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  _kFadeColor.withValues(alpha: 0),
                                  _kFadeColor.withValues(alpha: 0.92),
                                  _kFadeColor,
                                ],
                                stops: const [0, 0.5, 1],
                              ),
                            ),
                            child: isOwner
                                ? Row(
                                    children: [
                                      Expanded(child: _buildContributeButton()),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _requestWithdrawal,
                                          icon: const Icon(
                                            Icons.account_balance_outlined,
                                          ),
                                          label: const Text('Rút quỹ'),
                                        ),
                                      ),
                                    ],
                                  )
                                : _buildContributeButton(),
                          ),
                        ),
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

  // ---------------------------------------------------------------------------
  // Nút "Thêm tiền vào quỹ"
  // ---------------------------------------------------------------------------
  Widget _buildContributeButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF63ADFA), Color(0xFF3E8EF7)],
        ),
        borderRadius: BorderRadius.circular(27),
        boxShadow: const [
          BoxShadow(
            color: Color(0x403E8EF7),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(27),
          ),
        ),
        onPressed: _openContributePage,
        icon: const Icon(
          Icons.add_circle_rounded,
          size: 22,
          color: AppColors.white,
        ),
        label: const Text(
          'Thêm tiền vào quỹ',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Thẻ tổng quan quỹ
  // ---------------------------------------------------------------------------
  Widget _buildHeroBalanceCard(
    List<GroupMemberModel> members,
    List<GroupContributionModel> history,
    Map<int, double> contributedByUser,
  ) {
    final totalContributed = contributedByUser.values.fold<double>(
      0,
      (a, b) => a + b,
    );
    final info = GroupCategoryInfo.of(_group.groupName, _group.purpose);
    final cat = info.style;
    final role = _roleColors(_group.myRole);
    final subtitle = info.description.isNotEmpty ? info.description : cat.label;
    final hasTarget = _group.targetAmount > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, Color(0xFFEEF5FF)],
        ),
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: const Color(0xFFDCE8F8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x101E293B),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hàng đầu: icon danh mục + tên + vai trò
          Row(
            children: [
              GroupCategoryTile(style: cat, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _group.groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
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
              _buildChip(_roleLabel(_group.myRole), bg: role.bg, fg: role.fg),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'Số dư quỹ hiện tại',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          GroupVndText(
            amount: _group.balance,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),

          // Tiến độ mục tiêu hoặc tỷ lệ đóng góp
          if (hasTarget) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Container(
                height: 8,
                width: double.infinity,
                color: const Color(0xFFE8EEF6),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: _group.progress.clamp(0.0, 1.0).toDouble(),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4CA8FF), Color(0xFF8B65F6)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_group.progressPercent}% hoàn thành',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _blue,
                  ),
                ),
                _buildGoalText(_group.targetAmount),
              ],
            ),
          ] else if (totalContributed > 0 && members.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: List.generate(members.length, (i) {
                    final amount = contributedByUser[members[i].userId] ?? 0;
                    if (amount <= 0) return const SizedBox.shrink();
                    final flex = ((amount / totalContributed) * 1000)
                        .round()
                        .clamp(1, 1000);
                    return Expanded(
                      flex: flex,
                      child: Container(
                        margin: const EdgeInsets.only(right: 2),
                        color: GroupMemberAvatar
                            .palette[i % GroupMemberAvatar.palette.length],
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tỷ lệ đóng góp của các thành viên',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Thống kê nhanh
          Row(
            children: [
              Expanded(
                child: _buildStatBox(
                  icon: Icons.groups_rounded,
                  iconColor: const Color(0xFF7C5CF0),
                  iconBg: const Color(0xFFF1ECFF),
                  value: '${members.length}',
                  label: 'Thành viên',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatBox(
                  icon: Icons.receipt_long_rounded,
                  iconColor: _successGreen,
                  iconBg: _successGreenSoft,
                  value: '${history.length}',
                  label: 'Lượt đóng góp',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECF8)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Thẻ đóng góp thành viên (dạng danh sách + tỷ lệ %)
  // ---------------------------------------------------------------------------
  Widget _buildMembersCard(
    List<GroupMemberModel> members,
    Map<int, double> contributedByUser,
  ) {
    final total = contributedByUser.values.fold<double>(0, (a, b) => a + b);
    const maxShown = 4;
    final shown = members.take(maxShown).toList();
    final hiddenCount = members.length - shown.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
            icon: Icons.groups_rounded,
            iconColor: const Color(0xFF7C5CF0),
            iconBg: const Color(0xFFF1ECFF),
            title: 'Đóng góp thành viên',
            linkText: '${members.length} người',
            onLinkTap: _openMembersPage,
          ),
          const SizedBox(height: 16),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có thành viên nào',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            ...List.generate(shown.length, (i) {
              final m = shown[i];
              final amount = contributedByUser[m.userId] ?? 0.0;
              final share = total > 0
                  ? (amount / total).clamp(0.0, 1.0).toDouble()
                  : 0.0;
              final color = GroupMemberAvatar
                  .palette[i % GroupMemberAvatar.palette.length];
              final pct = (share * 100).round();

              return Padding(
                padding: EdgeInsets.only(
                  bottom: i == shown.length - 1 ? 0 : 16,
                ),
                child: Row(
                  children: [
                    GroupMemberAvatar(
                      fullName: m.fullName,
                      size: 42,
                      color: color,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  m.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GroupVndText(
                                amount: amount,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: Container(
                                    height: 6,
                                    color: const Color(0xFFE8EEF6),
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: share,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: color,
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 34,
                                child: Text(
                                  '$pct%',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          if (hiddenCount > 0) ...[
            const SizedBox(height: 14),
            InkWell(
              onTap: _openMembersPage,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F9FD),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Xem thêm $hiddenCount thành viên',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _blue,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Thẻ hoạt động gần đây
  // ---------------------------------------------------------------------------
  Widget _buildRecentActivityCard(
    List<GroupContributionModel> history,
    List<GroupMemberModel> members,
  ) {
    final shown = history.take(3).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
            icon: Icons.history_rounded,
            iconColor: _blue,
            iconBg: const Color(0xFFE6F0FE),
            title: 'Hoạt động gần đây',
            linkText: 'Lịch sử',
            onLinkTap: _openHistoryPage,
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FD),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.inbox_rounded, size: 28, color: Color(0xFF94A3B8)),
                  SizedBox(height: 8),
                  Text(
                    'Chưa có hoạt động đóng góp nào',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(shown.length, (i) {
              return Column(
                children: [
                  if (i > 0)
                    const Divider(height: 22, color: Color(0xFFEEF2F6)),
                  _buildActivityRow(shown[i], members),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _buildActivityRow(
    GroupContributionModel item,
    List<GroupMemberModel> members,
  ) {
    final timeStr = DateFormat('dd/MM · HH:mm').format(item.transactionTime);
    final desc = item.description?.trim() ?? '';
    final isWithdrawal = item.transactionType == 'WITHDRAW';
    // Bỏ câu mặc định lặp lại cho gọn; chỉ hiện ghi chú thật của người đóng góp.
    final hasCustomNote =
        desc.isNotEmpty && !desc.startsWith('Đóng góp vào quỹ');
    final subtitle = hasCustomNote ? '$timeStr · $desc' : timeStr;
    final memberIndex = members.indexWhere((m) => m.userId == item.userId);
    final avatarColor =
        GroupMemberAvatar.palette[(memberIndex < 0 ? 0 : memberIndex) %
            GroupMemberAvatar.palette.length];

    return Row(
      children: [
        // Avatar người đóng góp (giống thẻ "Đóng góp thành viên")
        GroupMemberAvatar(
          fullName: item.contributorName,
          size: 42,
          color: avatarColor,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isWithdrawal
                    ? 'Rút quỹ · ${item.contributorName}'
                    : item.contributorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GroupVndText(
          amount: item.amount,
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
          color: isWithdrawal ? const Color(0xFFC94A4A) : _successGreen,
          prefix: isWithdrawal ? '-' : '+',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Thành phần dùng chung
  // ---------------------------------------------------------------------------
  Widget _buildCardHeader({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String linkText,
    required VoidCallback onLinkTap,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ),
        InkWell(
          onTap: onLinkTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.only(
              left: 11,
              right: 5,
              top: 5,
              bottom: 5,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF5FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  linkText,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _blue,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18, color: _blue),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String label, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildGoalText(double targetAmount) {
    final formattedNumber = CurrencyFormatter.formatVnd(
      targetAmount,
      withSymbol: false,
    );
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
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
}
