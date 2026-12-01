import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/storage/auth_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/group_vnd_text.dart';
import '../widgets/keepoo_background.dart';

class GroupHistoryPage extends StatefulWidget {
  final FinanceGroupModel group;
  final GroupRemoteDataSource? groupDataSource;
  final VoidCallback? onAddMoneyTap;

  const GroupHistoryPage({
    super.key,
    required this.group,
    this.groupDataSource,
    this.onAddMoneyTap,
  });

  @override
  State<GroupHistoryPage> createState() => _GroupHistoryPageState();
}

class _GroupHistoryPageState extends State<GroupHistoryPage> {
  late final GroupRemoteDataSource _groupDataSource;
  late Future<List<GroupContributionModel>> _historyFuture;
  bool _onlyMine = false;

  static const Color _successGreen = Color(0xFF159A62);
  static const Color _successGreenSoft = Color(0xFFDDF5E9);

  @override
  void initState() {
    super.initState();
    _groupDataSource = widget.groupDataSource ?? GroupRemoteDataSource();
    _reload();
  }

  void _reload() {
    setState(() {
      _historyFuture = _groupDataSource.getContributionHistory(widget.group.groupId);
    });
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final formatted = DateFormat('dd/MM/yyyy').format(date);

    if (target == today) return 'Hôm nay · $formatted';
    if (target == today.subtract(const Duration(days: 1))) return 'Hôm qua · $formatted';
    return formatted;
  }

  BoxDecoration _cardDecoration({double radius = 20}) {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(radius),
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
    final currentUserId = AuthSession.instance.userId;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<GroupContributionModel>>(
            future: _historyFuture,
            builder: (context, snapshot) {
              final allList = snapshot.data ?? [];
              final totalGroup = allList.fold<double>(0, (s, e) => s + e.amount);
              final totalMine = allList
                  .where((e) => currentUserId != null && e.userId == currentUserId)
                  .fold<double>(0, (s, e) => s + e.amount);

              final displayList = _onlyMine
                  ? allList.where((e) => currentUserId != null && e.userId == currentUserId).toList()
                  : allList;

              return Column(
                children: [
                  const GroupTopBar(title: 'Lịch sử góp tiền'),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    decoration: _cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tổng nhóm đã góp',
                                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                              ),
                              const SizedBox(height: 6),
                              GroupVndText(amount: totalGroup, fontSize: 18),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 42, color: const Color(0xFFE2E8F0)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bạn đã góp',
                                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                              ),
                              const SizedBox(height: 6),
                              GroupVndText(amount: totalMine, fontSize: 18),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      children: [
                        _buildFilterTab(
                          label: 'Của tôi',
                          selected: _onlyMine,
                          onTap: () => setState(() => _onlyMine = true),
                        ),
                        _buildFilterTab(
                          label: 'Toàn nhóm',
                          selected: !_onlyMine,
                          onTap: () => setState(() => _onlyMine = false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                        : displayList.isEmpty
                        ? const Center(
                      child: Text(
                        'Chưa có lịch sử đóng góp nào',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    )
                        : RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: displayList.length,
                        itemBuilder: (context, index) {
                          final item = displayList[index];
                          final dateHeader = _formatDateHeader(item.transactionTime);
                          final prevHeader = index > 0
                              ? _formatDateHeader(displayList[index - 1].transactionTime)
                              : null;
                          final showHeader = dateHeader != prevHeader;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showHeader)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: index == 0 ? 4 : 14,
                                    bottom: 8,
                                  ),
                                  child: Text(
                                    dateHeader,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              _buildHistoryCard(item),
                              const SizedBox(height: 10),
                            ],
                          );
                        },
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
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onAddMoneyTap?.call();
                        },
                        child: const Text(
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

  Widget _buildFilterTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.navy : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(GroupContributionModel item) {
    final timeStr = DateFormat('HH:mm').format(item.transactionTime);
    final walletNote = (item.description != null && item.description!.isNotEmpty)
        ? item.description!
        : 'Chuyển từ ví cá nhân';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(radius: 18),
      child: Row(
        children: [
          GroupMemberAvatar(fullName: item.contributorName, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.contributorName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$timeStr · $walletNote',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GroupVndText(
                amount: item.amount,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _successGreen,
                prefix: '+',
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _successGreenSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Thành công',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _successGreen,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
