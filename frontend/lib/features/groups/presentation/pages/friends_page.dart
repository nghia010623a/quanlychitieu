import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../widgets/group_dialogs.dart';
import '../widgets/group_member_avatar.dart';
import '../widgets/group_top_bar.dart';
import '../widgets/keepoo_background.dart';
import 'add_friend_page.dart';
import 'friend_requests_page.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, this.friendDataSource});

  final FriendRemoteDataSource? friendDataSource;

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  late final FriendRemoteDataSource _friendDataSource;
  final _searchCtrl = TextEditingController();
  late Future<List<dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _reloadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reloadAll() {
    setState(() {
      _dataFuture = Future.wait([
        _friendDataSource.getFriends(),
        _friendDataSource.getIncomingRequests(),
      ]);
    });
  }

  Future<void> _openAddFriendPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddFriendPage(friendDataSource: _friendDataSource),
      ),
    );
    _reloadAll();
  }

  Future<void> _openFriendRequestsPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FriendRequestsPage(friendDataSource: _friendDataSource),
      ),
    );
    _reloadAll();
  }

  void _showError(Object error) {
    if (!mounted) return;
    final msg = error is ApiException ? error.message : 'Có lỗi xảy ra, vui lòng thử lại';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _confirmUnfriend(FriendUserModel friend) async {
    final confirmed = await showUnfriendDialog(context, friendName: friend.fullName);
    if (!confirmed) return;
    try {
      await _friendDataSource.unfriend(friend.userId);
      _reloadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã hủy kết bạn với ${friend.fullName}')),
        );
      }
    } catch (e) {
      _showError(e);
    }
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _dataFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final errMsg = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Không thể tải danh sách bạn bè';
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

              final allFriends = (snapshot.data?[0] as List<FriendUserModel>?) ?? [];
              final incoming = (snapshot.data?[1] as List<FriendRequestModel>?) ?? [];
              final keyword = _searchCtrl.text.trim().toLowerCase();
              final filteredFriends = allFriends
                  .where(
                    (f) =>
                f.fullName.toLowerCase().contains(keyword) ||
                    f.phone.contains(keyword) ||
                    f.nickname.toLowerCase().contains(keyword),
              )
                  .toList();

              final isLoading = snapshot.connectionState == ConnectionState.waiting;
              final hasFriends = allFriends.isNotEmpty;

              return Column(
                children: [
                  GroupTopBar(
                    title: 'Bạn bè',
                    bottomPadding: 14,
                    trailing: GroupSquareIconButton(
                      icon: Icons.person_add_alt_outlined,
                      onTap: _openAddFriendPage,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _openFriendRequestsPage,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: _cardDecoration(),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.person_add_alt_1_outlined,
                                color: AppColors.navy,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lời mời kết bạn',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    incoming.isEmpty
                                        ? 'Chưa có lời mời nào'
                                        : '${incoming.length} lời mời đang chờ bạn',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: isLoading
                        ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                        : !hasFriends
                        ? _buildEmptyState()
                        : _buildPopulatedState(allFriends.length, filteredFriends),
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
                        onPressed: _openAddFriendPage,
                        child: Text(
                          hasFriends ? 'Thêm bạn bè' : 'Tìm kiếm bạn bè',
                          style: const TextStyle(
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

  Widget _buildPopulatedState(int totalCount, List<FriendUserModel> filteredFriends) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Tìm trong danh sách bạn bè',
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
                'Bạn bè',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              Text(
                '$totalCount người',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reloadAll(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: filteredFriends.isEmpty
                  ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: _cardDecoration(),
                child: const Text(
                  'Không tìm thấy bạn bè phù hợp',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                ),
              )
                  : Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: _cardDecoration(),
                child: Column(
                  children: List.generate(filteredFriends.length, (i) {
                    final f = filteredFriends[i];
                    return Column(
                      children: [
                        if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Row(
                            children: [
                              GroupMemberAvatar(fullName: f.fullName, size: 42),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      f.fullName,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      f.phone.isNotEmpty ? f.phone : '@${f.nickname}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              MenuAnchor(
                                alignmentOffset: const Offset(-128, 4),
                                style: MenuStyle(
                                  backgroundColor: WidgetStateProperty.all(AppColors.white),
                                  elevation: WidgetStateProperty.all(8),
                                  shadowColor:
                                  WidgetStateProperty.all(const Color(0x1F182232)),
                                  padding: WidgetStateProperty.all(const EdgeInsets.all(6)),
                                  shape: WidgetStateProperty.all(
                                    RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: const BorderSide(
                                        color: Color(0xFFF1F5F9),
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                menuChildren: [
                                  Material(
                                    color: AppColors.shoppingSurface,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        Future.delayed(const Duration(milliseconds: 120), () {
                                          if (mounted) _confirmUnfriend(f);
                                        });
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.person_remove_outlined,
                                              color: AppColors.danger,
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Hủy kết bạn',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.danger,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                builder: (context, controller, child) {
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      if (controller.isOpen) {
                                        controller.close();
                                      } else {
                                        controller.open();
                                      }
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.more_vert_rounded,
                                        color: AppColors.muted,
                                        size: 20,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4)),
                ],
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có bạn bè nào',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tìm bạn qua số điện thoại để cùng góp quỹ và chia sẻ chi tiêu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}