import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

  static const Color _successGreen = Color(0xFF159A62);
  static const Color _successGreenSoft = Color(0xFFDDF5E9);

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

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A1E293B),
          blurRadius: 16,
          offset: Offset(0, 4),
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
                      Text(errMsg, style: const TextStyle(color: AppColors.muted)),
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

              final Map<int, double> contributedByUser = {};
              for (final tx in history) {
                contributedByUser[tx.userId] = (contributedByUser[tx.userId] ?? 0) + tx.amount;
              }

              return Column(
                children: [
                  GroupTopBar(
                    title: 'Chi tiết quỹ',
                    trailing: (canInvite && memberData != null)
                        ? GroupSquareIconButton(
                      icon: Icons.person_add_alt_outlined,
                      onTap: () => _openInvitePage(memberData),
                    )
                        : null,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _reloadAll(),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          _buildHeroBalanceCard(members, contributedByUser),
                          const SizedBox(height: 16),
                          _buildMembersCard(members, contributedByUser),
                          const SizedBox(height: 16),
                          _buildRecentActivityCard(history),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        onPressed: _openContributePage,
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                        label: const Text(
                          'Thêm tiền vào quỹ',
                          style: TextStyle(
                            fontSize: 15,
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

  Widget _buildHeroBalanceCard(
      List<GroupMemberModel> members,
      Map<int, double> contributedByUser,
      ) {
    final totalContributed = contributedByUser.values.fold<double>(0, (a, b) => a + b);

    return Container(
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
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.savings_outlined, color: Color(0xFF3699ED), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _group.groupName,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    if (_group.purpose != null && _group.purpose!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _group.purpose!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _roleLabel(_group.myRole),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Số dư quỹ hiện tại',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.muted),
          ),
          const SizedBox(height: 4),
          GroupVndText(
            amount: _group.balance,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
          if (_group.targetAmount > 0) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGoalText(_group.targetAmount),
                Text(
                  '${_group.progressPercent}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3699ED),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _group.progress,
                minHeight: 7,
                backgroundColor: AppColors.progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF3699ED)),
              ),
            ),
          ] else if (totalContributed > 0 && members.isNotEmpty) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 7,
                child: Row(
                  children: List.generate(members.length, (i) {
                    final amount = contributedByUser[members[i].userId] ?? 0;
                    if (amount <= 0) return const SizedBox.shrink();
                    final flex = ((amount / totalContributed) * 1000).round().clamp(1, 1000);
                    return Expanded(
                      flex: flex,
                      child: Container(
                        margin: EdgeInsets.only(right: i < members.length - 1 ? 2 : 0),
                        color: GroupMemberAvatar.palette[i % GroupMemberAvatar.palette.length],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMembersCard(
      List<GroupMemberModel> members,
      Map<int, double> contributedByUser,
      ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Đóng góp thành viên',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              InkWell(
                onTap: _openMembersPage,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      Text(
                        '${members.length} người',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3699ED),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF3699ED)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(members.take(3).length, (i) {
              final m = members[i];
              final totalContributed = contributedByUser[m.userId] ?? 0.0;
              final badgeColor = GroupMemberAvatar.palette[i % GroupMemberAvatar.palette.length];

              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < members.take(3).length - 1 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      GroupMemberAvatar(
                        fullName: m.fullName,
                        size: 42,
                        color: badgeColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        m.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      GroupVndText(
                        amount: totalContributed,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityCard(List<GroupContributionModel> history) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Hoạt động gần đây',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              InkWell(
                onTap: _openHistoryPage,
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      Text(
                        'Lịch sử',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3699ED),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF3699ED)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Chưa có hoạt động đóng góp nào',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            ...List.generate(history.take(3).length, (i) {
              final item = history[i];
              return Column(
                children: [
                  if (i > 0) const Divider(height: 20, color: Color(0xFFEEF2F6)),
                  _buildActivityRow(item),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _buildActivityRow(GroupContributionModel item) {
    final timeStr = DateFormat('dd/MM · HH:mm').format(item.transactionTime);
    final note = (item.description != null && item.description!.isNotEmpty)
        ? item.description!
        : 'Đóng góp vào quỹ';

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _successGreenSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.south_west_rounded, color: _successGreen, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.contributorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$note · $timeStr',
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
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: _successGreen,
          prefix: '+',
        ),
      ],
    );
  }

  Widget _buildGoalText(double targetAmount) {
    final formattedNumber = CurrencyFormatter.formatVnd(targetAmount, withSymbol: false);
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