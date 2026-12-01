import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/group_vnd_text.dart';
import '../widgets/keepoo_background.dart';
import 'friends_page.dart';
import 'group_detail_page.dart';
import 'group_form_page.dart';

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

  BoxDecoration _cardDecoration({Border? border}) {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      border: border,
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

              return Column(
                children: [
                  GroupTopBar(
                    title: 'Quỹ nhóm',
                    titleFontSize: 22,
                    showBackButton: widget.showBackButton && Navigator.canPop(context),
                    trailing: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FriendsPage(friendDataSource: _friendDataSource),
                          ),
                        );
                        _reloadAll();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFDCE7F5)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x081E293B),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.people_alt_outlined,
                              size: 17,
                              color: Color(0xFF3699ED),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Bạn bè',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [AppColors.white, Color(0xFFF0F6FF)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFFDCE7F5)),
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
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Tổng số dư các quỹ',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: AppColors.primarySoft,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: const Icon(
                                        Icons.account_balance_wallet_outlined,
                                        color: Color(0xFF3699ED),
                                        size: 19,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                GroupVndText(
                                  amount: totalBalance,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.white.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFE6EFFA)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.folder_special_outlined,
                                        size: 16,
                                        color: Color(0xFF3699ED),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${groups.length} quỹ đang tham gia',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                      if (invites.isNotEmpty) ...[
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF7ED),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: const Color(0xFFFED7AA)),
                                          ),
                                          child: Text(
                                            '${invites.length} lời mời chờ',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFC2410C),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (invites.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Lời mời tham gia quỹ',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${invites.length} mới',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF3699ED),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...invites.map(
                                  (inv) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildGroupInviteCard(inv),
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Quỹ của bạn',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text(
                                '${groups.length} quỹ',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (groups.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
                              decoration: _cardDecoration(),
                              child: Column(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.savings_outlined,
                                      color: Color(0xFF3699ED),
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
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
                                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...groups.map(
                                  (group) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _buildGroupCard(group),
                              ),
                            ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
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
                        icon: const Icon(Icons.add_rounded, size: 22),
                        label: const Text(
                          'Tạo quỹ mới',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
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

  Widget _buildGroupInviteCard(GroupInviteModel invite) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(
        border: Border.all(color: const Color(0xFFC5DCF7), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  Icons.group_add_outlined,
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
                      invite.groupName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${invite.invitedByName} mời bạn · ${invite.memberCount} thành viên',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (invite.purpose != null && invite.purpose!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                invite.purpose!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, false),
                    child: const Text(
                      'Từ chối',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.navy,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, true),
                    child: const Text(
                      'Tham gia',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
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

  Widget _buildGroupCard(FinanceGroupModel group) {
    final roleLabel = switch (group.myRole) {
      'OWNER' => 'Trưởng quỹ',
      'MANAGER' => 'Quản lý',
      _ => 'Thành viên',
    };
    final isLeader = group.myRole == 'OWNER' || group.myRole == 'MANAGER';

    return InkWell(
      borderRadius: BorderRadius.circular(22),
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
        padding: const EdgeInsets.all(18),
        decoration: _cardDecoration(border: Border.all(color: const Color(0xFFEEF2F6))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.savings_outlined,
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
                        group.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (group.purpose != null && group.purpose!.trim().isNotEmpty) ...[
                            Flexible(child: _buildPillChip(group.purpose!, isHighlight: false)),
                            const SizedBox(width: 6),
                          ],
                          _buildPillChip(roleLabel, isHighlight: isLeader),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 22),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                GroupVndText(amount: group.balance, fontSize: 20, fontWeight: FontWeight.w800),
                if (group.targetAmount > 0)
                  Text(
                    '${group.progressPercent}% mục tiêu',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF3699ED),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            if (group.targetAmount > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: group.progress,
                  minHeight: 6,
                  backgroundColor: AppColors.progressTrack,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF3699ED)),
                ),
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: Color(0xFFF1F5F9)),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (group.members.isNotEmpty) ...[
                      _buildOverlappingAvatars(group.members),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      '${group.memberCount} thành viên',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                if (group.targetAmount > 0)
                  Text(
                    'Đích: ${CurrencyFormatter.formatVnd(group.targetAmount)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlappingAvatars(List<GroupMemberModel> members) {
    final visible = members.take(3).toList();
    final width = 24.0 + (visible.length - 1) * 16.0;

    return SizedBox(
      width: width,
      height: 24,
      child: Stack(
        children: List.generate(visible.length, (i) {
          final m = visible[i];
          final color = GroupMemberAvatar.palette[i % GroupMemberAvatar.palette.length];
          return Positioned(
            left: i * 16.0,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Color.alphaBlend(color.withValues(alpha: 0.16), AppColors.white),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                GroupMemberAvatar.initialsOf(m.fullName),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildPillChip(String label, {required bool isHighlight}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: isHighlight ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
          color: isHighlight ? const Color(0xFF3699ED) : const Color(0xFF475569),
        ),
      ),
    );
  }
}