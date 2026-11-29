import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/auth_session.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/keepoo_background.dart';
import 'group_invite_page.dart';

class GroupMembersPage extends StatefulWidget {
  final FinanceGroupModel group;
  final GroupRemoteDataSource? groupDataSource;
  final FriendRemoteDataSource? friendDataSource;

  const GroupMembersPage({
    super.key,
    required this.group,
    this.groupDataSource,
    this.friendDataSource,
  });

  @override
  State<GroupMembersPage> createState() => _GroupMembersPageState();
}

class _GroupMembersPageState extends State<GroupMembersPage> {
  late final GroupRemoteDataSource _groupDataSource;
  late final FriendRemoteDataSource _friendDataSource;
  late Future<List<dynamic>> _dataFuture;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _pillBg = Color(0xFFE8F1FC);

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _reload();
  }

  void _reload() {
    setState(() {
      _dataFuture = Future.wait([
        _groupDataSource.getGroupMembers(widget.group.groupId),
        _groupDataSource.getContributionHistory(widget.group.groupId),
      ]);
    });
  }

  void _showError(Object e) {
    if (!mounted) return;
    final msg = e is ApiException ? e.message : 'Thao tác thất bại, vui lòng thử lại';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
    );
  }

  String _roleText(String role) {
    switch (role) {
      case 'OWNER':
        return 'Chủ nhóm';
      case 'MANAGER':
        return 'Quản lý';
      default:
        return 'Thành viên';
    }
  }

  Future<void> _openInvitePage(GroupMemberListModel memberList) async {
    final unavailableIds = <int>{
      ...memberList.members.map((m) => m.userId),
      ...memberList.pendingInvites.map((m) => m.userId),
    };
    final invited = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupInvitePage(
          group: widget.group,
          unavailableUserIds: unavailableIds,
          groupDataSource: _groupDataSource,
          friendDataSource: _friendDataSource,
        ),
      ),
    );
    if (invited == true) _reload();
  }

  Future<void> _onLeaveGroupTap(String myRole) async {
    if (myRole == 'OWNER') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Không thể rời nhóm',
            style: TextStyle(fontWeight: FontWeight.w800, color: _navyText),
          ),
          content: const Text(
            'Bạn đang là Chủ nhóm. Vui lòng chuyển quyền Chủ nhóm cho thành viên khác trước khi rời nhóm.',
            style: TextStyle(color: _mutedText, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Đã hiểu',
                style: TextStyle(fontWeight: FontWeight.w700, color: _navyText),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Rời khỏi quỹ nhóm?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _navyText),
        ),
        content: Text(
          'Bạn có chắc chắn muốn rời khỏi "${widget.group.groupName}" không?',
          style: const TextStyle(color: _mutedText, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(color: _mutedText)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Rời nhóm',
              style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB8504A)),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _groupDataSource.leaveGroup(widget.group.groupId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bạn đã rời khỏi quỹ nhóm')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError(e);
    }
  }

  void _confirmTransferOwner(GroupMemberModel member) {
    _showConfirmActionDialog(
      icon: Icons.manage_accounts_outlined,
      iconBgColor: _pillBg,
      iconColor: _navyText,
      title: 'Chuyển quyền chủ nhóm cho ${member.fullName}?',
      description:
      'Bạn sẽ trở thành thành viên thường và không còn quyền quản lý thành viên của quỹ này.',
      confirmLabel: 'Chuyển quyền',
      confirmBgColor: _skyBlue,
      confirmTextColor: _navyText,
      onConfirm: () async {
        try {
          await _groupDataSource.updateMemberRole(widget.group.groupId, member.userId, 'OWNER');
          _reload();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Đã chuyển quyền Chủ nhóm cho ${member.fullName}')),
            );
          }
        } catch (e) {
          _showError(e);
        }
      },
    );
  }

  void _confirmRemoveMember(GroupMemberModel member) {
    _showConfirmActionDialog(
      icon: Icons.person_remove_outlined,
      iconBgColor: const Color(0xFFFDF0F0),
      iconColor: const Color(0xFFB8504A),
      title: 'Xóa ${member.fullName} khỏi quỹ?',
      description:
      'Thành viên này sẽ không còn thấy quỹ trong danh sách của họ. Bạn vẫn có thể mời lại sau.',
      confirmLabel: 'Xóa khỏi quỹ',
      confirmBgColor: const Color(0xFFB8504A),
      confirmTextColor: Colors.white,
      onConfirm: () async {
        try {
          await _groupDataSource.removeMember(widget.group.groupId, member.userId);
          _reload();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Đã xóa ${member.fullName} khỏi quỹ')),
            );
          }
        } catch (e) {
          _showError(e);
        }
      },
    );
  }

  void _showConfirmActionDialog({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String description,
    required String confirmLabel,
    required Color confirmBgColor,
    required Color confirmTextColor,
    required Future<void> Function() onConfirm,
  }) {
    showDialog(
      context: context,
      barrierColor: const Color(0x66182232),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _navyText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _mutedText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmBgColor,
                    foregroundColor: confirmTextColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await onConfirm();
                  },
                  child: Text(
                    confirmLabel,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D1E293B),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _navyText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Không',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _navyText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AuthSession.instance.userId;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _dataFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final errMsg = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Không thể tải danh sách thành viên';
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errMsg, style: const TextStyle(color: _mutedText)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _reload, child: const Text('Thử lại')),
                    ],
                  ),
                );
              }

              final memberList = snapshot.data?[0] as GroupMemberListModel?;
              final members = memberList?.members ?? [];
              final pendingList = memberList?.pendingInvites ?? [];
              final myRole = memberList?.myRole ?? widget.group.myRole;
              final canInvite = myRole == 'OWNER' || myRole == 'MANAGER';
              final isOwner = myRole == 'OWNER';

              final history = (snapshot.data?[1] as List<GroupContributionModel>?) ?? [];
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
                        _squareIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Thành viên quỹ',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _navyText,
                            ),
                          ),
                        ),
                        if (canInvite && memberList != null)
                          _squareIconButton(
                            icon: Icons.person_add_alt_outlined,
                            onTap: () => _openInvitePage(memberList),
                          ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator(color: _skyBlue))
                        : RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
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
                                const SizedBox(height: 10),
                                ...List.generate(members.length, (i) {
                                  final m = members[i];
                                  final contributed = contributedByUser[m.userId] ?? 0.0;
                                  return Column(
                                    children: [
                                      if (i > 0) const Divider(height: 20, color: Color(0xFFEEF2F6)),
                                      _buildMemberRow(
                                        m,
                                        contributedAmount: contributed,
                                        showOwnerMenu: isOwner && m.userId != currentUserId,
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          if (pendingList.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: _cardDecoration(),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Đang chờ phản hồi',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: _navyText,
                                        ),
                                      ),
                                      Text(
                                        '${pendingList.length} lời mời',
                                        style: const TextStyle(fontSize: 13, color: _mutedText),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ...List.generate(pendingList.length, (i) {
                                    final item = pendingList[i];
                                    return Column(
                                      children: [
                                        if (i > 0) const Divider(height: 20, color: Color(0xFFEEF2F6)),
                                        _buildPendingRow(item, canRevoke: canInvite),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, size: 17, color: _mutedText),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Chủ nhóm cần chuyển quyền cho thành viên khác trước khi rời nhóm.',
                                  style: TextStyle(fontSize: 12.5, color: _mutedText, height: 1.4),
                                ),
                              ),
                            ],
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
                              onPressed: () => _onLeaveGroupTap(myRole),
                              child: const Text(
                                'Rời nhóm',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ),
                        if (canInvite && memberList != null) ...[
                          const SizedBox(width: 14),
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
                                onPressed: () => _openInvitePage(memberList),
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

  Widget _buildMemberRow(
      GroupMemberModel m, {
        required double contributedAmount,
        required bool showOwnerMenu,
      }) {
    final isOwner = m.role == 'OWNER';
    final amountStr = CurrencyFormatter.formatVnd(contributedAmount, withSymbol: false);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.person, size: 38, color: Color(0xFF262626)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        m.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isOwner ? const Color(0xFFDCE9FA) : _pillBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _roleText(m.role),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isOwner ? FontWeight.w700 : FontWeight.w600,
                          color: isOwner ? _navyText : _mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: _mutedText),
                    children: [
                      TextSpan(text: 'Đã góp $amountStr '),
                      const TextSpan(text: 'đ', style: TextStyle(decoration: TextDecoration.underline)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showOwnerMenu)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: _mutedText, size: 20),
              color: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onSelected: (value) {
                if (value == 'OWNER') {
                  _confirmTransferOwner(m);
                } else if (value == 'REMOVE') {
                  _confirmRemoveMember(m);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'OWNER',
                  child: Text(
                    'Chuyển quyền chủ nhóm',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _navyText,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'REMOVE',
                  child: Text(
                    'Xóa khỏi quỹ',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB8504A),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPendingRow(GroupMemberModel item, {required bool canRevoke}) {
    return Row(
      children: [
        const Icon(Icons.person, size: 38, color: Color(0xFF262626)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.fullName,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
              ),
              const SizedBox(height: 3),
              Text(
                item.invitedTimeText,
                style: const TextStyle(fontSize: 12, color: _mutedText),
              ),
            ],
          ),
        ),
        if (canRevoke)
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: _pillBg,
              foregroundColor: _navyText,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () async {
              try {
                await _groupDataSource.revokeInvite(widget.group.groupId, item.userId);
                _reload();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Đã thu hồi lời mời gửi tới ${item.fullName}')),
                  );
                }
              } catch (e) {
                _showError(e);
              }
            },
            child: const Text('Thu hồi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }

  Widget _squareIconButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: const Color(0xFFE9F0FA), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: _navyText, size: 20),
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