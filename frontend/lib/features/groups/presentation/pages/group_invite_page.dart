import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/datasources/group_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../../data/models/group_models.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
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
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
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
                  .where(
                    (f) =>
                f.fullName.toLowerCase().contains(keyword) || f.phone.contains(keyword),
              )
                  .toList();

              return Column(
                children: [
                  const GroupTopBar(title: 'Mời bạn bè vào quỹ'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Tìm bạn bè theo tên hoặc SĐT',
                        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.muted,
                          size: 20,
                        ),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Bạn bè của bạn',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        Text(
                          'Đã chọn ${_selectedIds.length}',
                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                        : filteredFriends.isEmpty
                        ? const Center(
                      child: Text(
                        'Chưa có bạn bè phù hợp để mời',
                        style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                      ),
                    )
                        : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.white,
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
                          children: List.generate(filteredFriends.length, (i) {
                            final f = filteredFriends[i];
                            final inGroup = _isAlreadyInOrInvited(f.userId);
                            final isSelected = _selectedIds.contains(f.userId);

                            return Column(
                              children: [
                                if (i > 0)
                                  const Divider(height: 1, color: Color(0xFFEEF2F6)),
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
                                        GroupMemberAvatar(
                                          fullName: f.fullName,
                                          size: 42,
                                          muted: inGroup,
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
                                                  color: inGroup
                                                      ? AppColors.muted
                                                      : AppColors.navy,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                f.phone.isNotEmpty
                                                    ? f.phone
                                                    : '@${f.nickname}',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: inGroup
                                                      ? AppColors.placeholder
                                                      : AppColors.muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (inGroup)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'Đã mời / Trong quỹ',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.muted,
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
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : Colors.transparent,
                                              border: Border.all(
                                                color: isSelected
                                                    ? AppColors.primary
                                                    : const Color(0xFFCBD5E1),
                                                width: 1.6,
                                              ),
                                            ),
                                            child: isSelected
                                                ? const Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: AppColors.navy,
                                            )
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
                          backgroundColor: _selectedIds.isNotEmpty
                              ? AppColors.primary
                              : AppColors.disabledSurface,
                          foregroundColor:
                          _selectedIds.isNotEmpty ? AppColors.navy : AppColors.muted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        onPressed: _selectedIds.isNotEmpty ? _sendInvites : null,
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
                          'Gửi lời mời (${_selectedIds.length})',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color:
                            _selectedIds.isNotEmpty ? AppColors.navy : AppColors.muted,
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