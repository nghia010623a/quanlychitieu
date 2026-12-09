// import 'dart:math' as math;
// import 'package:flutter/material.dart';
// import '../../../../core/network/api_client.dart';
// import '../../../../core/theme/app_colors.dart';
// import '../../../../core/utils/currency_formatter.dart';
// import '../../data/datasources/friend_remote_data_source.dart';
// import '../../data/datasources/group_remote_data_source.dart';
// import '../../data/models/group_models.dart';
// import '../widgets/group_member_avatar.dart';
// import '../widgets/group_vnd_text.dart';
// import '../widgets/keepoo_background.dart';
// import 'friends_page.dart';
// import 'group_detail_page.dart';
// import 'group_form_page.dart';
//
// /// Màu nền dùng cho lớp mờ dần phía dưới danh sách (khớp KeepooBackground).
// const Color _kFadeColor = Color(0xFFF5F7FD);
//
// class GroupListPage extends StatefulWidget {
//   const GroupListPage({
//     super.key,
//     this.groupDataSource,
//     this.friendDataSource,
//     this.showBackButton = true,
//   });
//
//   final GroupRemoteDataSource? groupDataSource;
//   final FriendRemoteDataSource? friendDataSource;
//   final bool showBackButton;
//
//   @override
//   State<GroupListPage> createState() => _GroupListPageState();
// }
//
// class _GroupListPageState extends State<GroupListPage> {
//   late final GroupRemoteDataSource _groupDataSource;
//   late final FriendRemoteDataSource _friendDataSource;
//   late Future<List<dynamic>> _dataFuture;
//
//   @override
//   void initState() {
//     super.initState();
//     _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
//     _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
//     _reloadAll();
//   }
//
//   void _reloadAll() {
//     setState(() {
//       _dataFuture = Future.wait([
//         _groupDataSource.getMyGroups(),
//         _groupDataSource.getMyGroupInvites(),
//       ]);
//     });
//   }
//
//   void _showError(Object e) {
//     if (!mounted) return;
//     final msg = e is ApiException ? e.message : 'Thao tác thất bại, vui lòng thử lại';
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
//     );
//   }
//
//   Future<void> _respondGroupInvite(GroupInviteModel invite, bool accept) async {
//     try {
//       await _groupDataSource.respondGroupInvite(invite.groupId, accept);
//       _reloadAll();
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(
//               accept
//                   ? 'Đã tham gia quỹ "${invite.groupName}"'
//                   : 'Đã từ chối lời mời tham gia "${invite.groupName}"',
//             ),
//           ),
//         );
//       }
//     } catch (e) {
//       _showError(e);
//     }
//   }
//
//   // ---------------------------------------------------------------------------
//   // Style dùng chung cho mọi thẻ => đảm bảo các thẻ luôn thẳng hàng, đồng đều
//   // ---------------------------------------------------------------------------
//   static const double _cardRadius = 24;
//   static const double _cardPadding = 18;
//
//   BoxDecoration _cardDecoration({Color borderColor = const Color(0xFFE8EFF8)}) {
//     return BoxDecoration(
//       color: AppColors.white,
//       borderRadius: BorderRadius.circular(_cardRadius),
//       border: Border.all(color: borderColor, width: 1.2),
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
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: KeepooBackground(
//         child: SafeArea(
//           child: FutureBuilder<List<dynamic>>(
//             future: _dataFuture,
//             builder: (context, snapshot) {
//               if (snapshot.connectionState == ConnectionState.waiting) {
//                 return const Center(
//                   child: CircularProgressIndicator(color: AppColors.primary),
//                 );
//               }
//               if (snapshot.hasError) {
//                 final errMsg = snapshot.error is ApiException
//                     ? (snapshot.error as ApiException).message
//                     : 'Không thể tải danh sách quỹ nhóm';
//                 return Center(
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Text(errMsg, style: const TextStyle(color: AppColors.muted)),
//                       const SizedBox(height: 10),
//                       ElevatedButton(onPressed: _reloadAll, child: const Text('Thử lại')),
//                     ],
//                   ),
//                 );
//               }
//
//               final groups = (snapshot.data?[0] as List<FinanceGroupModel>?) ?? [];
//               final invites = (snapshot.data?[1] as List<GroupInviteModel>?) ?? [];
//               final totalBalance = groups.fold<double>(0, (sum, g) => sum + g.balance);
//               final canPop = widget.showBackButton && Navigator.canPop(context);
//
//               return Column(
//                 children: [
//                   // 1. Header
//                   Padding(
//                     padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
//                     child: Row(
//                       children: [
//                         if (canPop) ...[
//                           InkWell(
//                             borderRadius: BorderRadius.circular(12),
//                             onTap: () => Navigator.pop(context),
//                             child: Container(
//                               width: 38,
//                               height: 38,
//                               decoration: BoxDecoration(
//                                 color: AppColors.white.withValues(alpha: 0.9),
//                                 borderRadius: BorderRadius.circular(12),
//                                 border: Border.all(color: const Color(0xFFDCE7F5)),
//                               ),
//                               child: const Icon(
//                                 Icons.arrow_back_rounded,
//                                 size: 20,
//                                 color: AppColors.navy,
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 10),
//                         ],
//                         const Text(
//                           'Quỹ nhóm',
//                           style: TextStyle(
//                             fontSize: 23,
//                             fontWeight: FontWeight.w800,
//                             color: AppColors.navy,
//                             letterSpacing: -0.3,
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                         const _KeepooBrandBadge(),
//                         const Spacer(),
//                         _buildFriendsButton(hasNotification: invites.isNotEmpty),
//                       ],
//                     ),
//                   ),
//
//                   // 2. Nội dung + nút nổi
//                   Expanded(
//                     child: Stack(
//                       children: [
//                         RefreshIndicator(
//                           onRefresh: () async => _reloadAll(),
//                           child: ListView(
//                             physics: const AlwaysScrollableScrollPhysics(),
//                             padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
//                             children: [
//                               _buildHeroCard(
//                                 totalBalance: totalBalance,
//                                 groupCount: groups.length,
//                                 inviteCount: invites.length,
//                               ),
//
//                               if (invites.isNotEmpty) ...[
//                                 const SizedBox(height: 26),
//                                 _buildSectionHeader(
//                                   'Lời mời tham gia quỹ',
//                                   trailing: _buildCountPill('${invites.length} mới'),
//                                 ),
//                                 const SizedBox(height: 12),
//                                 ...invites.map(
//                                       (inv) => Padding(
//                                     padding: const EdgeInsets.only(bottom: 14),
//                                     child: _buildGroupInviteCard(inv),
//                                   ),
//                                 ),
//                               ],
//
//                               const SizedBox(height: 26),
//                               _buildSectionHeader(
//                                 'Quỹ của bạn',
//                                 trailing: Text(
//                                   '${groups.length} quỹ',
//                                   style: const TextStyle(
//                                     fontSize: 13.5,
//                                     fontWeight: FontWeight.w600,
//                                     color: AppColors.muted,
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(height: 14),
//
//                               if (groups.isEmpty)
//                                 _buildEmptyState()
//                               else
//                                 ...groups.map(
//                                       (g) => Padding(
//                                     padding: const EdgeInsets.only(bottom: 14),
//                                     child: _buildGroupCard(g),
//                                   ),
//                                 ),
//                             ],
//                           ),
//                         ),
//
//                         // Lớp mờ dần + nút Tạo quỹ mới
//                         Positioned(
//                           left: 0,
//                           right: 0,
//                           bottom: 0,
//                           child: IgnorePointer(
//                             ignoring: false,
//                             child: Container(
//                               padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
//                               decoration: BoxDecoration(
//                                 gradient: LinearGradient(
//                                   begin: Alignment.topCenter,
//                                   end: Alignment.bottomCenter,
//                                   colors: [
//                                     _kFadeColor.withValues(alpha: 0),
//                                     _kFadeColor.withValues(alpha: 0.92),
//                                     _kFadeColor,
//                                   ],
//                                   stops: const [0, 0.5, 1],
//                                 ),
//                               ),
//                               child: _buildCreateButton(),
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
//   // ---------------------------------------------------------------------------
//   // Các khối giao diện
//   // ---------------------------------------------------------------------------
//
//   Widget _buildSectionHeader(String title, {required Widget trailing}) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           title,
//           style: const TextStyle(
//             fontSize: 17,
//             fontWeight: FontWeight.w800,
//             color: AppColors.navy,
//           ),
//         ),
//         trailing,
//       ],
//     );
//   }
//
//   Widget _buildCountPill(String text) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//       decoration: BoxDecoration(
//         color: const Color(0xFFE0F2FE),
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Text(
//         text,
//         style: const TextStyle(
//           fontSize: 12,
//           fontWeight: FontWeight.w700,
//           color: Color(0xFF0284C7),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildCreateButton() {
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
//         onPressed: () async {
//           final created = await Navigator.push<bool>(
//             context,
//             MaterialPageRoute(
//               builder: (_) => GroupFormPage(groupDataSource: _groupDataSource),
//             ),
//           );
//           if (created == true) _reloadAll();
//         },
//         icon: const Icon(Icons.add_rounded, size: 22, color: AppColors.white),
//         label: const Text(
//           'Tạo quỹ mới',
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
//   Widget _buildHeroCard({
//     required double totalBalance,
//     required int groupCount,
//     required int inviteCount,
//   }) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: const LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [Color(0xFFFFFFFF), Color(0xFFEEF5FF)],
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
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       'Tổng số dư các quỹ',
//                       style: TextStyle(
//                         fontSize: 13.5,
//                         color: AppColors.muted,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 6),
//                     GroupVndText(
//                       amount: totalBalance,
//                       fontSize: 30,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 10),
//               const _HeroWalletCoinsIcon(),
//             ],
//           ),
//           const SizedBox(height: 16),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
//             decoration: BoxDecoration(
//               color: AppColors.white.withValues(alpha: 0.92),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: const Color(0xFFE3ECF8)),
//             ),
//             child: Row(
//               children: [
//                 const _MiniWalletBadge(),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         '$groupCount quỹ đang tham gia',
//                         style: const TextStyle(
//                           fontSize: 13,
//                           fontWeight: FontWeight.w700,
//                           color: AppColors.navy,
//                         ),
//                       ),
//                       if (inviteCount > 0) ...[
//                         const SizedBox(height: 2),
//                         Text(
//                           '$inviteCount lời mời đang chờ',
//                           style: const TextStyle(
//                             fontSize: 11.5,
//                             fontWeight: FontWeight.w500,
//                             color: AppColors.muted,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//                 const _MiniAvatarCluster(),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildEmptyState() {
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
//       decoration: _cardDecoration(),
//       child: Column(
//         children: [
//           const _CategoryTile(style: _CategoryStyle.general, size: 56),
//           const SizedBox(height: 14),
//           const Text(
//             'Chưa có quỹ nhóm nào',
//             style: TextStyle(
//               fontSize: 15,
//               fontWeight: FontWeight.w800,
//               color: AppColors.navy,
//             ),
//           ),
//           const SizedBox(height: 4),
//           const Text(
//             'Tạo quỹ chung đầu tiên để cùng bạn bè tiết kiệm và theo dõi chi tiêu.',
//             textAlign: TextAlign.center,
//             style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildFriendsButton({required bool hasNotification}) {
//     return InkWell(
//       borderRadius: BorderRadius.circular(22),
//       onTap: () async {
//         await Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => FriendsPage(friendDataSource: _friendDataSource),
//           ),
//         );
//         _reloadAll();
//       },
//       child: Stack(
//         clipBehavior: Clip.none,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//             decoration: BoxDecoration(
//               color: AppColors.white.withValues(alpha: 0.95),
//               borderRadius: BorderRadius.circular(22),
//               border: Border.all(color: const Color(0xFFD5E4F7)),
//               boxShadow: const [
//                 BoxShadow(
//                   color: Color(0x0A1E293B),
//                   blurRadius: 10,
//                   offset: Offset(0, 3),
//                 ),
//               ],
//             ),
//             child: const Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 _ColorfulFriendsIcon(),
//                 SizedBox(width: 7),
//                 Text(
//                   'Bạn bè',
//                   style: TextStyle(
//                     fontSize: 13.5,
//                     fontWeight: FontWeight.w700,
//                     color: AppColors.navy,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (hasNotification)
//             Positioned(
//               top: -1,
//               right: 2,
//               child: Container(
//                 width: 9,
//                 height: 9,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFF3E8EF7),
//                   shape: BoxShape.circle,
//                   border: Border.all(color: AppColors.white, width: 1.5),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
//
//   /// Thẻ lời mời: cùng khung, cùng bo góc, cùng icon tile với thẻ quỹ.
//   Widget _buildGroupInviteCard(GroupInviteModel invite) {
//     final purpose = invite.purpose?.trim() ?? '';
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(_cardPadding),
//       decoration: _cardDecoration(borderColor: const Color(0xFFC5DCF7)),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 52,
//                 height: 52,
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                     colors: [Color(0xFFE0F2FE), Color(0xFFEDE9FE)],
//                   ),
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: const Icon(
//                   Icons.group_add_rounded,
//                   color: Color(0xFF3E8EF7),
//                   size: 25,
//                 ),
//               ),
//               const SizedBox(width: 14),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       invite.groupName,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(
//                         fontSize: 16.5,
//                         fontWeight: FontWeight.w800,
//                         color: AppColors.navy,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       '${invite.invitedByName} mời bạn · ${invite.memberCount} thành viên',
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           if (purpose.isNotEmpty) ...[
//             const SizedBox(height: 14),
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
//               decoration: BoxDecoration(
//                 color: const Color(0xFFF6F9FD),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(Icons.notes_rounded, size: 15, color: AppColors.muted),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       purpose,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//           const SizedBox(height: 16),
//           Row(
//             children: [
//               Expanded(
//                 child: SizedBox(
//                   height: 44,
//                   child: OutlinedButton(
//                     style: OutlinedButton.styleFrom(
//                       foregroundColor: AppColors.navy,
//                       side: const BorderSide(color: Color(0xFFE2E8F0)),
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
//                     ),
//                     onPressed: () => _respondGroupInvite(invite, false),
//                     child: const Text(
//                       'Từ chối',
//                       style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: SizedBox(
//                   height: 44,
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color(0xFF4F9CF9),
//                       foregroundColor: AppColors.white,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
//                     ),
//                     onPressed: () => _respondGroupInvite(invite, true),
//                     child: const Text(
//                       'Tham gia',
//                       style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   /// Thẻ quỹ: mọi thẻ đều có CÙNG cấu trúc 4 tầng, nên luôn đều chằn chặn:
//   /// 1) Icon + tên + mô tả 1 dòng  2) Số dư + vai trò
//   /// 3) Tiến độ (chỉ khi có mục tiêu) 4) Thành viên + danh mục
//   Widget _buildGroupCard(FinanceGroupModel group) {
//     final cat = _categoryOf(group);
//     final roleLabel = switch (group.myRole) {
//       'OWNER' => 'Trưởng quỹ',
//       'MANAGER' => 'Quản lý',
//       _ => 'Thành viên',
//     };
//     final roleColors = switch (group.myRole) {
//       'OWNER' => (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7E22CE)),
//       'MANAGER' => (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0369A1)),
//       _ => (bg: const Color(0xFFF1F5F9), fg: const Color(0xFF475569)),
//     };
//
//     final purpose = group.purpose?.trim() ?? '';
//     final subtitle = purpose.isNotEmpty ? purpose : 'Chưa có mô tả';
//     final hasTarget = group.targetAmount > 0;
//     final progressValue =
//     hasTarget ? group.progress.clamp(0.0, 1.0).toDouble() : 0.0;
//     final progressPct = hasTarget ? group.progressPercent : 0;
//
//     return InkWell(
//       borderRadius: BorderRadius.circular(_cardRadius),
//       onTap: () async {
//         await Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => GroupDetailPage(
//               group: group,
//               groupDataSource: _groupDataSource,
//               friendDataSource: _friendDataSource,
//             ),
//           ),
//         );
//         _reloadAll();
//       },
//       child: Container(
//         width: double.infinity,
//         padding: const EdgeInsets.all(_cardPadding),
//         decoration: _cardDecoration(),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Tầng 1: icon + tên + mô tả + mũi tên
//             Row(
//               children: [
//                 _CategoryTile(style: cat, size: 52),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         group.groupName,
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                         style: const TextStyle(
//                           fontSize: 16.5,
//                           fontWeight: FontWeight.w800,
//                           color: AppColors.navy,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         subtitle,
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                         style: const TextStyle(
//                           fontSize: 12.5,
//                           fontWeight: FontWeight.w500,
//                           color: AppColors.muted,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Container(
//                   width: 30,
//                   height: 30,
//                   decoration: const BoxDecoration(
//                     color: Color(0xFFF3F6FB),
//                     shape: BoxShape.circle,
//                   ),
//                   child: const Icon(
//                     Icons.chevron_right_rounded,
//                     color: AppColors.muted,
//                     size: 20,
//                   ),
//                 ),
//               ],
//             ),
//
//             const SizedBox(height: 16),
//
//             // Tầng 2: số dư + vai trò
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.end,
//               children: [
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'Số dư hiện tại',
//                         style: TextStyle(
//                           fontSize: 11.5,
//                           fontWeight: FontWeight.w600,
//                           color: AppColors.muted,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       GroupVndText(
//                         amount: group.balance,
//                         fontSize: 22,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ],
//                   ),
//                 ),
//                 _buildChip(roleLabel, bg: roleColors.bg, fg: roleColors.fg),
//               ],
//             ),
//
//             // Tầng 3: tiến độ (chỉ hiện khi quỹ có đặt mục tiêu)
//             if (hasTarget) ...[
//               const SizedBox(height: 14),
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(99),
//                 child: Container(
//                   height: 8,
//                   width: double.infinity,
//                   color: const Color(0xFFE8EEF6),
//                   alignment: Alignment.centerLeft,
//                   child: FractionallySizedBox(
//                     widthFactor: progressValue,
//                     child: Container(
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(99),
//                         gradient: const LinearGradient(
//                           colors: [Color(0xFF4CA8FF), Color(0xFF8B65F6)],
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     '$progressPct% hoàn thành',
//                     style: const TextStyle(
//                       fontSize: 12,
//                       fontWeight: FontWeight.w700,
//                       color: AppColors.navy,
//                     ),
//                   ),
//                   Text(
//                     'Mục tiêu ${CurrencyFormatter.formatVnd(group.targetAmount)}',
//                     style: const TextStyle(
//                       fontSize: 12,
//                       fontWeight: FontWeight.w500,
//                       color: AppColors.muted,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//
//             const SizedBox(height: 14),
//             Container(height: 1, color: const Color(0xFFF0F4FA)),
//             const SizedBox(height: 12),
//
//             // Tầng 4: thành viên + danh mục
//             Row(
//               children: [
//                 _buildOverlappingAvatars(group.members, group.memberCount),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     '${group.memberCount} thành viên',
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                     style: const TextStyle(
//                       fontSize: 12.5,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.muted,
//                     ),
//                   ),
//                 ),
//                 _buildChip(cat.label, bg: cat.bg, fg: cat.fg, icon: cat.icon),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildOverlappingAvatars(List<GroupMemberModel> members, int totalCount) {
//     const pastelBgColors = [
//       Color(0xFF93A8F8),
//       Color(0xFF6ED3A5),
//       Color(0xFFF39A9E),
//     ];
//
//     final visible = members.take(3).toList();
//     final itemCount = visible.isNotEmpty ? visible.length : math.min(totalCount, 3);
//     final extraCount = totalCount > itemCount ? totalCount - itemCount : 0;
//     final totalBadges = itemCount + (extraCount > 0 ? 1 : 0);
//
//     if (totalBadges == 0) return const SizedBox.shrink();
//
//     const size = 28.0;
//     const overlap = 19.0;
//     final width = size + (totalBadges - 1) * overlap;
//
//     return SizedBox(
//       width: width,
//       height: size,
//       child: Stack(
//         children: [
//           ...List.generate(itemCount, (i) {
//             final initials = visible.isNotEmpty
//                 ? GroupMemberAvatar.initialsOf(visible[i].fullName)
//                 : ['MA', 'TN', 'DH'][i % 3];
//             return Positioned(
//               left: i * overlap,
//               child: Container(
//                 width: size,
//                 height: size,
//                 decoration: BoxDecoration(
//                   color: pastelBgColors[i % pastelBgColors.length],
//                   shape: BoxShape.circle,
//                   border: Border.all(color: AppColors.white, width: 2),
//                 ),
//                 alignment: Alignment.center,
//                 child: Text(
//                   initials,
//                   style: const TextStyle(
//                     fontSize: 9,
//                     fontWeight: FontWeight.w800,
//                     color: AppColors.white,
//                   ),
//                 ),
//               ),
//             );
//           }),
//           if (extraCount > 0)
//             Positioned(
//               left: itemCount * overlap,
//               child: Container(
//                 width: size,
//                 height: size,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFE2E8F0),
//                   shape: BoxShape.circle,
//                   border: Border.all(color: AppColors.white, width: 2),
//                 ),
//                 alignment: Alignment.center,
//                 child: Text(
//                   '+$extraCount',
//                   style: const TextStyle(
//                     fontSize: 9,
//                     fontWeight: FontWeight.w800,
//                     color: AppColors.slate,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildChip(
//       String label, {
//         required Color bg,
//         required Color fg,
//         IconData? icon,
//       }) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (icon != null) ...[
//             Icon(icon, size: 13, color: fg),
//             const SizedBox(width: 4),
//           ],
//           Text(
//             label,
//             maxLines: 1,
//             style: TextStyle(
//               fontSize: 11.5,
//               fontWeight: FontWeight.w700,
//               color: fg,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ============================================================================
// // DANH MỤC QUỸ: icon + màu thống nhất (thay cho các icon heo đất lộn xộn)
// // ============================================================================
//
// class _CategoryStyle {
//   const _CategoryStyle({
//     required this.label,
//     required this.icon,
//     required this.bg,
//     required this.fg,
//     required this.gradient,
//   });
//
//   final String label;
//   final IconData icon;
//   final Color bg;
//   final Color fg;
//   final List<Color> gradient;
//
//   static const travel = _CategoryStyle(
//     label: 'Du lịch',
//     icon: Icons.flight_takeoff_rounded,
//     bg: Color(0xFFE0F2FE),
//     fg: Color(0xFF0369A1),
//     gradient: [Color(0xFF7DC4FF), Color(0xFF3E8EF7)],
//   );
//   static const food = _CategoryStyle(
//     label: 'Ăn uống',
//     icon: Icons.restaurant_rounded,
//     bg: Color(0xFFFFEFE0),
//     fg: Color(0xFFC2410C),
//     gradient: [Color(0xFFFFB86B), Color(0xFFF97316)],
//   );
//   static const rent = _CategoryStyle(
//     label: 'Phòng trọ',
//     icon: Icons.home_rounded,
//     bg: Color(0xFFDCFCE7),
//     fg: Color(0xFF15803D),
//     gradient: [Color(0xFF6EE7B7), Color(0xFF10B981)],
//   );
//   static const family = _CategoryStyle(
//     label: 'Gia đình',
//     icon: Icons.favorite_rounded,
//     bg: Color(0xFFFFE4E6),
//     fg: Color(0xFFBE123C),
//     gradient: [Color(0xFFFDA4AF), Color(0xFFF43F5E)],
//   );
//   static const general = _CategoryStyle(
//     label: 'Quỹ chung',
//     icon: Icons.savings_rounded,
//     bg: Color(0xFFF3E8FF),
//     fg: Color(0xFF7E22CE),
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
//
// // ============================================================================
// // CÁC ICON VECTOR (KHÔNG CẦN ASSET ẢNH NGOÀI)
// // ============================================================================
//
// class _KeepooBrandBadge extends StatelessWidget {
//   const _KeepooBrandBadge();
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
//       decoration: BoxDecoration(
//         color: AppColors.white.withValues(alpha: 0.92),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: const Color(0xFFDCE8F8)),
//         boxShadow: const [
//           BoxShadow(
//             color: Color(0x081E293B),
//             blurRadius: 8,
//             offset: Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           SizedBox(
//             width: 16,
//             height: 16,
//             child: CustomPaint(painter: _MiniMoneyBagPainter()),
//           ),
//           const SizedBox(width: 5),
//           const Text(
//             'Keepoo',
//             style: TextStyle(
//               fontSize: 12.5,
//               fontWeight: FontWeight.w800,
//               color: Color(0xFF3E8EF7),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _MiniMoneyBagPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final w = size.width;
//     final h = size.height;
//     final bagPaint = Paint()..color = const Color(0xFF4F9CF9);
//     final coinPaint = Paint()..color = const Color(0xFFFBBF24);
//     final tiePaint = Paint()..color = const Color(0xFFF59E0B);
//
//     canvas.drawCircle(Offset(w * 0.45, h * 0.62), w * 0.36, bagPaint);
//     canvas.drawRRect(
//       RRect.fromRectAndRadius(
//         Rect.fromLTWH(w * 0.25, h * 0.22, w * 0.4, h * 0.16),
//         const Radius.circular(3),
//       ),
//       tiePaint,
//     );
//     canvas.drawCircle(Offset(w * 0.72, h * 0.35), w * 0.22, coinPaint);
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
//
// class _ColorfulFriendsIcon extends StatelessWidget {
//   const _ColorfulFriendsIcon();
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: 22,
//       height: 18,
//       child: CustomPaint(painter: _ColorfulFriendsPainter()),
//     );
//   }
// }
//
// class _ColorfulFriendsPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final w = size.width;
//     final h = size.height;
//
//     void drawPerson(double cx, double headR, double bodyW, Color color) {
//       final p = Paint()..color = color;
//       canvas.drawCircle(Offset(cx, h * 0.32), headR, p);
//       canvas.drawRRect(
//         RRect.fromRectAndCorners(
//           Rect.fromLTWH(cx - bodyW / 2, h * 0.54, bodyW, h * 0.42),
//           topLeft: Radius.circular(bodyW / 2),
//           topRight: Radius.circular(bodyW / 2),
//           bottomLeft: const Radius.circular(3),
//           bottomRight: const Radius.circular(3),
//         ),
//         p,
//       );
//     }
//
//     drawPerson(w * 0.22, h * 0.16, w * 0.32, const Color(0xFFA855F7));
//     drawPerson(w * 0.78, h * 0.16, w * 0.32, const Color(0xFFF59E0B));
//     drawPerson(w * 0.50, h * 0.19, w * 0.38, const Color(0xFF3E8EF7));
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
//
// class _HeroWalletCoinsIcon extends StatelessWidget {
//   const _HeroWalletCoinsIcon();
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: 54,
//       height: 50,
//       child: CustomPaint(painter: _HeroWalletCoinsPainter()),
//     );
//   }
// }
//
// class _HeroWalletCoinsPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final w = size.width;
//     final h = size.height;
//
//     final goldDark = Paint()..color = const Color(0xFFF59E0B);
//     final goldLight = Paint()..color = const Color(0xFFFACC15);
//     canvas.drawCircle(Offset(w * 0.52, h * 0.28), w * 0.15, goldDark);
//     canvas.drawCircle(Offset(w * 0.52, h * 0.28), w * 0.11, goldLight);
//
//     canvas.drawCircle(Offset(w * 0.70, h * 0.22), w * 0.17, goldDark);
//     canvas.drawCircle(Offset(w * 0.70, h * 0.22), w * 0.13, goldLight);
//
//     final walletRect = RRect.fromRectAndRadius(
//       Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.66, h * 0.54),
//       const Radius.circular(11),
//     );
//     final walletPaint = Paint()
//       ..shader = const LinearGradient(
//         begin: Alignment.topLeft,
//         end: Alignment.bottomRight,
//         colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
//       ).createShader(walletRect.outerRect);
//     canvas.drawRRect(walletRect, walletPaint);
//
//     final claspRect = RRect.fromRectAndRadius(
//       Rect.fromLTWH(w * 0.68, h * 0.45, w * 0.24, h * 0.20),
//       const Radius.circular(6),
//     );
//     canvas.drawRRect(claspRect, Paint()..color = const Color(0xFF1D4ED8));
//     canvas.drawCircle(
//       Offset(w * 0.76, h * 0.55),
//       w * 0.04,
//       Paint()..color = const Color(0xFFDBEAFE),
//     );
//
//     for (int i = 0; i < 3; i++) {
//       final y = h * (0.78 - i * 0.08);
//       canvas.drawOval(
//         Rect.fromCenter(center: Offset(w * 0.24, y), width: w * 0.30, height: h * 0.11),
//         goldDark,
//       );
//       canvas.drawOval(
//         Rect.fromCenter(center: Offset(w * 0.24, y - 1.5), width: w * 0.30, height: h * 0.10),
//         goldLight,
//       );
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
//
// class _MiniWalletBadge extends StatelessWidget {
//   const _MiniWalletBadge();
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: 24,
//       height: 24,
//       child: CustomPaint(painter: _MiniWalletPainter()),
//     );
//   }
// }
//
// class _MiniWalletPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final w = size.width;
//     final h = size.height;
//
//     canvas.drawCircle(
//       Offset(w * 0.62, h * 0.28),
//       w * 0.18,
//       Paint()..color = const Color(0xFFFACC15),
//     );
//     canvas.drawRRect(
//       RRect.fromRectAndRadius(
//         Rect.fromLTWH(w * 0.12, h * 0.28, w * 0.76, h * 0.56),
//         const Radius.circular(6),
//       ),
//       Paint()..color = const Color(0xFF4F9CF9),
//     );
//     canvas.drawCircle(
//       Offset(w * 0.72, h * 0.56),
//       w * 0.07,
//       Paint()..color = AppColors.white,
//     );
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
//
// class _MiniAvatarCluster extends StatelessWidget {
//   const _MiniAvatarCluster();
//
//   @override
//   Widget build(BuildContext context) {
//     const items = [
//       (bg: Color(0xFFD1FAE5), shirt: Color(0xFF10B981), hair: Color(0xFF374151)),
//       (bg: Color(0xFFFFEDD5), shirt: Color(0xFFF97316), hair: Color(0xFF78350F)),
//       (bg: Color(0xFFF3E8FF), shirt: Color(0xFFA855F7), hair: Color(0xFF1E293B)),
//     ];
//
//     return SizedBox(
//       width: 66,
//       height: 28,
//       child: Stack(
//         children: List.generate(items.length, (i) {
//           final item = items[i];
//           return Positioned(
//             left: i * 19.0,
//             child: Container(
//               width: 28,
//               height: 28,
//               decoration: BoxDecoration(
//                 color: item.bg,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: AppColors.white, width: 1.6),
//               ),
//               child: CustomPaint(
//                 painter: _MiniFacePainter(shirtColor: item.shirt, hairColor: item.hair),
//               ),
//             ),
//           );
//         }),
//       ),
//     );
//   }
// }
//
// class _MiniFacePainter extends CustomPainter {
//   const _MiniFacePainter({required this.shirtColor, required this.hairColor});
//
//   final Color shirtColor;
//   final Color hairColor;
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final w = size.width;
//     final h = size.height;
//
//     canvas.drawRRect(
//       RRect.fromRectAndCorners(
//         Rect.fromLTWH(w * 0.22, h * 0.64, w * 0.56, h * 0.32),
//         topLeft: const Radius.circular(8),
//         topRight: const Radius.circular(8),
//       ),
//       Paint()..color = shirtColor,
//     );
//     canvas.drawCircle(
//       Offset(w * 0.50, h * 0.44),
//       w * 0.20,
//       Paint()..color = const Color(0xFFFDE68A),
//     );
//     canvas.drawArc(
//       Rect.fromCenter(center: Offset(w * 0.50, h * 0.41), width: w * 0.42, height: h * 0.38),
//       math.pi,
//       math.pi,
//       true,
//       Paint()..color = hairColor,
//     );
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
//



import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_category.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_vnd_text.dart';
import '../widgets/keepoo_background.dart';
import 'friends_page.dart';
import 'group_detail_page.dart';
import 'group_form_page.dart';

/// Màu nền dùng cho lớp mờ dần phía dưới danh sách (khớp KeepooBackground).
const Color _kFadeColor = Color(0xFFF5F7FD);

class GroupListPage extends StatefulWidget {
  const GroupListPage({
    super.key,
    this.groupDataSource,
    this.friendDataSource,
    this.showBackButton = true,
  });

  final GroupRemoteDataSource? groupDataSource;
  final FriendRemoteDataSource? friendDataSource;
  final bool showBackButton;

  @override
  State<GroupListPage> createState() => _GroupListPageState();
}

class _GroupListPageState extends State<GroupListPage> {
  late final GroupRemoteDataSource _groupDataSource;
  late final FriendRemoteDataSource _friendDataSource;
  late Future<List<dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _reloadAll();
  }

  void _reloadAll() {
    setState(() {
      _dataFuture = Future.wait([
        _groupDataSource.getMyGroups(),
        _groupDataSource.getMyGroupInvites(),
      ]);
    });
  }

  void _showError(Object e) {
    if (!mounted) return;
    final msg = e is ApiException ? e.message : 'Thao tác thất bại, vui lòng thử lại';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _respondGroupInvite(GroupInviteModel invite, bool accept) async {
    try {
      await _groupDataSource.respondGroupInvite(invite.groupId, accept);
      _reloadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept
                  ? 'Đã tham gia quỹ "${invite.groupName}"'
                  : 'Đã từ chối lời mời tham gia "${invite.groupName}"',
            ),
          ),
        );
      }
    } catch (e) {
      _showError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Style dùng chung cho mọi thẻ => đảm bảo các thẻ luôn thẳng hàng, đồng đều
  // ---------------------------------------------------------------------------
  static const double _cardRadius = 24;
  static const double _cardPadding = 18;

  BoxDecoration _cardDecoration({Color borderColor = const Color(0xFFE8EFF8)}) {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(_cardRadius),
      border: Border.all(color: borderColor, width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F1E293B),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _dataFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (snapshot.hasError) {
                final errMsg = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Không thể tải danh sách quỹ nhóm';
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errMsg, style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 10),
                      ElevatedButton(onPressed: _reloadAll, child: const Text('Thử lại')),
                    ],
                  ),
                );
              }

              final groups = (snapshot.data?[0] as List<FinanceGroupModel>?) ?? [];
              final invites = (snapshot.data?[1] as List<GroupInviteModel>?) ?? [];
              final totalBalance = groups.fold<double>(0, (sum, g) => sum + g.balance);
              final canPop = widget.showBackButton && Navigator.canPop(context);

              return Column(
                children: [
                  // 1. Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        if (canPop) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFDCE7F5)),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        const Text(
                          'Quỹ nhóm',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const _KeepooBrandBadge(),
                        const Spacer(),
                        _buildFriendsButton(hasNotification: invites.isNotEmpty),
                      ],
                    ),
                  ),

                  // 2. Nội dung + nút nổi
                  Expanded(
                    child: Stack(
                      children: [
                        RefreshIndicator(
                          onRefresh: () async => _reloadAll(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                            children: [
                              _buildHeroCard(
                                totalBalance: totalBalance,
                                groupCount: groups.length,
                                inviteCount: invites.length,
                              ),

                              if (invites.isNotEmpty) ...[
                                const SizedBox(height: 26),
                                _buildSectionHeader(
                                  'Lời mời tham gia quỹ',
                                  trailing: _buildCountPill('${invites.length} mới'),
                                ),
                                const SizedBox(height: 12),
                                ...invites.map(
                                      (inv) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _buildGroupInviteCard(inv),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 26),
                              _buildSectionHeader(
                                'Quỹ của bạn',
                                trailing: Text(
                                  '${groups.length} quỹ',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              if (groups.isEmpty)
                                _buildEmptyState()
                              else
                                ...groups.map(
                                      (g) => Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _buildGroupCard(g),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Lớp mờ dần + nút Tạo quỹ mới
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            ignoring: false,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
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
                              child: _buildCreateButton(),
                            ),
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
  // Các khối giao diện
  // ---------------------------------------------------------------------------

  Widget _buildSectionHeader(String title, {required Widget trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        trailing,
      ],
    );
  }

  Widget _buildCountPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0284C7),
        ),
      ),
    );
  }

  Widget _buildCreateButton() {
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
        ),
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => GroupFormPage(groupDataSource: _groupDataSource),
            ),
          );
          if (created == true) _reloadAll();
        },
        icon: const Icon(Icons.add_rounded, size: 22, color: AppColors.white),
        label: const Text(
          'Tạo quỹ mới',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard({
    required double totalBalance,
    required int groupCount,
    required int inviteCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFEEF5FF)],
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng số dư các quỹ',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GroupVndText(
                      amount: totalBalance,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const _HeroWalletCoinsIcon(),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE3ECF8)),
            ),
            child: Row(
              children: [
                const _MiniWalletBadge(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$groupCount quỹ đang tham gia',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      if (inviteCount > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          '$inviteCount lời mời đang chờ',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const _MiniAvatarCluster(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const GroupCategoryTile(style: GroupCategoryStyle.general, size: 56),
          const SizedBox(height: 14),
          const Text(
            'Chưa có quỹ nhóm nào',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tạo quỹ chung đầu tiên để cùng bạn bè tiết kiệm và theo dõi chi tiêu.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsButton({required bool hasNotification}) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FriendsPage(friendDataSource: _friendDataSource),
          ),
        );
        _reloadAll();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFD5E4F7)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A1E293B),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ColorfulFriendsIcon(),
                SizedBox(width: 7),
                Text(
                  'Bạn bè',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          if (hasNotification)
            Positioned(
              top: -1,
              right: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: const Color(0xFF3E8EF7),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Thẻ lời mời: cùng khung, cùng bo góc, cùng icon tile với thẻ quỹ.
  Widget _buildGroupInviteCard(GroupInviteModel invite) {
    final purpose = GroupCategoryInfo.of(invite.groupName, invite.purpose).description;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(_cardPadding),
      decoration: _cardDecoration(borderColor: const Color(0xFFC5DCF7)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFE0F2FE), Color(0xFFEDE9FE)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.group_add_rounded,
                  color: Color(0xFF3E8EF7),
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invite.groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${invite.invitedByName} mời bạn · ${invite.memberCount} thành viên',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (purpose.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FD),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notes_rounded, size: 15, color: AppColors.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      purpose,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, false),
                    child: const Text(
                      'Từ chối',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F9CF9),
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, true),
                    child: const Text(
                      'Tham gia',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Thẻ quỹ: mọi thẻ đều có CÙNG cấu trúc 4 tầng, nên luôn đều chằn chặn:
  /// 1) Icon + tên + mô tả 1 dòng  2) Số dư + vai trò
  /// 3) Tiến độ (chỉ khi có mục tiêu) 4) Thành viên + danh mục
  Widget _buildGroupCard(FinanceGroupModel group) {
    final info = GroupCategoryInfo.of(group.groupName, group.purpose);
    final cat = info.style;
    final roleLabel = switch (group.myRole) {
      'OWNER' => 'Trưởng quỹ',
      'MANAGER' => 'Quản lý',
      _ => 'Thành viên',
    };
    final roleColors = switch (group.myRole) {
      'OWNER' => (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7E22CE)),
      'MANAGER' => (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0369A1)),
      _ => (bg: const Color(0xFFF1F5F9), fg: const Color(0xFF475569)),
    };

    final subtitle = info.description.isNotEmpty ? info.description : cat.label;
    final hasTarget = group.targetAmount > 0;
    final progressValue =
    hasTarget ? group.progress.clamp(0.0, 1.0).toDouble() : 0.0;
    final progressPct = hasTarget ? group.progressPercent : 0;

    return InkWell(
      borderRadius: BorderRadius.circular(_cardRadius),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GroupDetailPage(
              group: group,
              groupDataSource: _groupDataSource,
              friendDataSource: _friendDataSource,
            ),
          ),
        );
        _reloadAll();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(_cardPadding),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tầng 1: icon + tên + mô tả + mũi tên
            Row(
              children: [
                GroupCategoryTile(style: cat, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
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
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F6FB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                    size: 20,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Tầng 2: số dư + vai trò
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Số dư hiện tại',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      GroupVndText(
                        amount: group.balance,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ],
                  ),
                ),
                _buildChip(roleLabel, bg: roleColors.bg, fg: roleColors.fg),
              ],
            ),

            // Tầng 3: tiến độ (chỉ hiện khi quỹ có đặt mục tiêu)
            if (hasTarget) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 8,
                  width: double.infinity,
                  color: const Color(0xFFE8EEF6),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progressValue,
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
                    '$progressPct% hoàn thành',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  Text(
                    'Mục tiêu ${CurrencyFormatter.formatVnd(group.targetAmount)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 14),
            Container(height: 1, color: const Color(0xFFF0F4FA)),
            const SizedBox(height: 12),

            // Tầng 4: thành viên + danh mục
            Row(
              children: [
                _buildOverlappingAvatars(group.members, group.memberCount),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${group.memberCount} thành viên',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                _buildChip(cat.label, bg: cat.bg, fg: cat.fg, icon: cat.icon),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlappingAvatars(List<GroupMemberModel> members, int totalCount) {
    const pastelBgColors = [
      Color(0xFF93A8F8),
      Color(0xFF6ED3A5),
      Color(0xFFF39A9E),
    ];

    final visible = members.take(3).toList();
    final itemCount = visible.isNotEmpty ? visible.length : math.min(totalCount, 3);
    final extraCount = totalCount > itemCount ? totalCount - itemCount : 0;
    final totalBadges = itemCount + (extraCount > 0 ? 1 : 0);

    if (totalBadges == 0) return const SizedBox.shrink();

    const size = 28.0;
    const overlap = 19.0;
    final width = size + (totalBadges - 1) * overlap;

    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          ...List.generate(itemCount, (i) {
            final initials = visible.isNotEmpty
                ? GroupMemberAvatar.initialsOf(visible[i].fullName)
                : ['MA', 'TN', 'DH'][i % 3];
            return Positioned(
              left: i * overlap,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: pastelBgColors[i % pastelBgColors.length],
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
            );
          }),
          if (extraCount > 0)
            Positioned(
              left: itemCount * overlap,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$extraCount',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChip(
      String label, {
        required Color bg,
        required Color fg,
        IconData? icon,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CÁC ICON VECTOR (KHÔNG CẦN ASSET ẢNH NGOÀI)
// ============================================================================

class _KeepooBrandBadge extends StatelessWidget {
  const _KeepooBrandBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCE8F8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x081E293B),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CustomPaint(painter: _MiniMoneyBagPainter()),
          ),
          const SizedBox(width: 5),
          const Text(
            'Keepoo',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3E8EF7),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMoneyBagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bagPaint = Paint()..color = const Color(0xFF4F9CF9);
    final coinPaint = Paint()..color = const Color(0xFFFBBF24);
    final tiePaint = Paint()..color = const Color(0xFFF59E0B);

    canvas.drawCircle(Offset(w * 0.45, h * 0.62), w * 0.36, bagPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.22, w * 0.4, h * 0.16),
        const Radius.circular(3),
      ),
      tiePaint,
    );
    canvas.drawCircle(Offset(w * 0.72, h * 0.35), w * 0.22, coinPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ColorfulFriendsIcon extends StatelessWidget {
  const _ColorfulFriendsIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 18,
      child: CustomPaint(painter: _ColorfulFriendsPainter()),
    );
  }
}

class _ColorfulFriendsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawPerson(double cx, double headR, double bodyW, Color color) {
      final p = Paint()..color = color;
      canvas.drawCircle(Offset(cx, h * 0.32), headR, p);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - bodyW / 2, h * 0.54, bodyW, h * 0.42),
          topLeft: Radius.circular(bodyW / 2),
          topRight: Radius.circular(bodyW / 2),
          bottomLeft: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        p,
      );
    }

    drawPerson(w * 0.22, h * 0.16, w * 0.32, const Color(0xFFA855F7));
    drawPerson(w * 0.78, h * 0.16, w * 0.32, const Color(0xFFF59E0B));
    drawPerson(w * 0.50, h * 0.19, w * 0.38, const Color(0xFF3E8EF7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeroWalletCoinsIcon extends StatelessWidget {
  const _HeroWalletCoinsIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 50,
      child: CustomPaint(painter: _HeroWalletCoinsPainter()),
    );
  }
}

class _HeroWalletCoinsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldDark = Paint()..color = const Color(0xFFF59E0B);
    final goldLight = Paint()..color = const Color(0xFFFACC15);
    canvas.drawCircle(Offset(w * 0.52, h * 0.28), w * 0.15, goldDark);
    canvas.drawCircle(Offset(w * 0.52, h * 0.28), w * 0.11, goldLight);

    canvas.drawCircle(Offset(w * 0.70, h * 0.22), w * 0.17, goldDark);
    canvas.drawCircle(Offset(w * 0.70, h * 0.22), w * 0.13, goldLight);

    final walletRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.66, h * 0.54),
      const Radius.circular(11),
    );
    final walletPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
      ).createShader(walletRect.outerRect);
    canvas.drawRRect(walletRect, walletPaint);

    final claspRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.68, h * 0.45, w * 0.24, h * 0.20),
      const Radius.circular(6),
    );
    canvas.drawRRect(claspRect, Paint()..color = const Color(0xFF1D4ED8));
    canvas.drawCircle(
      Offset(w * 0.76, h * 0.55),
      w * 0.04,
      Paint()..color = const Color(0xFFDBEAFE),
    );

    for (int i = 0; i < 3; i++) {
      final y = h * (0.78 - i * 0.08);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.24, y), width: w * 0.30, height: h * 0.11),
        goldDark,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.24, y - 1.5), width: w * 0.30, height: h * 0.10),
        goldLight,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniWalletBadge extends StatelessWidget {
  const _MiniWalletBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(painter: _MiniWalletPainter()),
    );
  }
}

class _MiniWalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawCircle(
      Offset(w * 0.62, h * 0.28),
      w * 0.18,
      Paint()..color = const Color(0xFFFACC15),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.28, w * 0.76, h * 0.56),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF4F9CF9),
    );
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.56),
      w * 0.07,
      Paint()..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniAvatarCluster extends StatelessWidget {
  const _MiniAvatarCluster();

  @override
  Widget build(BuildContext context) {
    const items = [
      (bg: Color(0xFFD1FAE5), shirt: Color(0xFF10B981), hair: Color(0xFF374151)),
      (bg: Color(0xFFFFEDD5), shirt: Color(0xFFF97316), hair: Color(0xFF78350F)),
      (bg: Color(0xFFF3E8FF), shirt: Color(0xFFA855F7), hair: Color(0xFF1E293B)),
    ];

    return SizedBox(
      width: 66,
      height: 28,
      child: Stack(
        children: List.generate(items.length, (i) {
          final item = items[i];
          return Positioned(
            left: i * 19.0,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: item.bg,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 1.6),
              ),
              child: CustomPaint(
                painter: _MiniFacePainter(shirtColor: item.shirt, hairColor: item.hair),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MiniFacePainter extends CustomPainter {
  const _MiniFacePainter({required this.shirtColor, required this.hairColor});

  final Color shirtColor;
  final Color hairColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.22, h * 0.64, w * 0.56, h * 0.32),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      ),
      Paint()..color = shirtColor,
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.44),
      w * 0.20,
      Paint()..color = const Color(0xFFFDE68A),
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.41), width: w * 0.42, height: h * 0.38),
      math.pi,
      math.pi,
      true,
      Paint()..color = hairColor,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
