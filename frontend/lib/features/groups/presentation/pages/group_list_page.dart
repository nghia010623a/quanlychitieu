import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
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

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _chipBg = Color(0xFFE8F1FC);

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
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _dataFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: _skyBlue));
              }
              if (snapshot.hasError) {
                final errMsg = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Không thể tải danh sách quỹ nhóm';
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errMsg, style: const TextStyle(color: _mutedText)),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Row(
                      children: [
                        if (widget.showBackButton && Navigator.canPop(context)) ...[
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
                        ],
                        const Expanded(
                          child: Text(
                            'Quỹ nhóm',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: _navyText,
                            ),
                          ),
                        ),
                        InkWell(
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
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFDCE7F5)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.people_alt_outlined, size: 17, color: _navyText),
                                SizedBox(width: 6),
                                Text(
                                  'Bạn bè',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _navyText,
                                  ),
                                ),
                              ],
                            ),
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
                            decoration: BoxDecoration(
                              color: Colors.white,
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
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Tổng số dư các quỹ',
                                      style: TextStyle(fontSize: 13.5, color: _mutedText, fontWeight: FontWeight.w500),
                                    ),
                                    Icon(
                                      Icons.account_balance_wallet_outlined,
                                      color: _skyBlue,
                                      size: 22,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _buildVndText(
                                  totalBalance,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${groups.length} quỹ đang tham gia',
                                  style: const TextStyle(fontSize: 13, color: _mutedText),
                                ),
                              ],
                            ),
                          ),

                          if (invites.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Lời mời tham gia quỹ',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: _navyText,
                                  ),
                                ),
                                Text(
                                  '${invites.length} lời mời',
                                  style: const TextStyle(fontSize: 13, color: _mutedText),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...invites.map((inv) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildGroupInviteCard(inv),
                            )),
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
                                  color: _navyText,
                                ),
                              ),
                              Text(
                                '${groups.length} quỹ',
                                style: const TextStyle(fontSize: 13, color: _mutedText),
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          if (groups.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Text(
                                  'Bạn chưa tham gia quỹ nhóm nào',
                                  style: TextStyle(color: _mutedText),
                                ),
                              ),
                            )
                          else
                            ...groups.map((group) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _buildGroupCard(group),
                            )),
                        ],
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _skyBlue,
                          foregroundColor: _navyText,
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
                        child: const Text(
                          '+ Tạo quỹ mới',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: _navyText,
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCE7F5)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A1E293B), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: _chipBg, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.group_add_outlined, color: _navyText, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invite.groupName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${invite.invitedByName} mời bạn · ${invite.memberCount} thành viên',
                      style: const TextStyle(fontSize: 12.5, color: _mutedText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (invite.purpose != null && invite.purpose!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              invite.purpose!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: _mutedText),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _skyBlue,
                      foregroundColor: _navyText,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, true),
                    child: const Text('Tham gia', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _chipBg,
                      foregroundColor: _navyText,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
                    ),
                    onPressed: () => _respondGroupInvite(invite, false),
                    child: const Text('Từ chối', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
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

    return GestureDetector(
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
        decoration: BoxDecoration(
          color: Colors.white,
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
            Text(
              group.groupName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _navyText,
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                if (group.purpose != null && group.purpose!.trim().isNotEmpty) ...[
                  Flexible(child: _buildPillChip(group.purpose!, isBold: false)),
                  const SizedBox(width: 8),
                ],
                _buildPillChip(roleLabel, isBold: true),
              ],
            ),
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                _buildVndText(group.balance, fontSize: 18.5, fontWeight: FontWeight.w800),
                if (group.targetAmount > 0)
                  Text(
                    '${group.progressPercent}%',
                    style: const TextStyle(fontSize: 13.5, color: _mutedText, fontWeight: FontWeight.w500),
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
                  backgroundColor: const Color(0xFFE7EEF6),
                  valueColor: const AlwaysStoppedAnimation<Color>(_skyBlue),
                ),
              ),
            ],
            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${group.memberCount} thành viên',
                  style: const TextStyle(fontSize: 12.5, color: _mutedText),
                ),
                if (group.targetAmount > 0)
                  Text(
                    'Mục tiêu ${CurrencyFormatter.formatVnd(group.targetAmount)}',
                    style: const TextStyle(fontSize: 12.5, color: _mutedText),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillChip(String label, {required bool isBold}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: _chipBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
          color: isBold ? _navyText : const Color(0xFF475569),
        ),
      ),
    );
  }

  Widget _buildVndText(double amount, {required double fontSize, required FontWeight fontWeight}) {
    final formattedNumber = CurrencyFormatter.formatVnd(amount, withSymbol: false);
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: _navyText,
        ),
        children: [
          TextSpan(text: '$formattedNumber '),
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