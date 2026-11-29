import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/models/friend_models.dart';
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

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _pillBg = Color(0xFFE8F1FC);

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
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
    );
  }

  void _confirmUnfriend(FriendUserModel friend) {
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
                  color: const Color(0xFFFDF0F0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.person_remove_outlined,
                  color: Color(0xFFB8504A),
                  size: 28,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Hủy kết bạn với ${friend.fullName}?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _navyText,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Hai bạn sẽ không còn thấy nhau trong danh sách bạn bè. Bạn vẫn có thể gửi lời mời lại sau.',
                textAlign: TextAlign.center,
                style: TextStyle(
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
                    backgroundColor: const Color(0xFFB8504A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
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
                  },
                  child: const Text(
                    'Hủy kết bạn',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
                      Text(errMsg, style: const TextStyle(color: _mutedText)),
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
                  .where((f) =>
              f.fullName.toLowerCase().contains(keyword) ||
                  f.phone.contains(keyword) ||
                  f.nickname.toLowerCase().contains(keyword))
                  .toList();

              final isLoading = snapshot.connectionState == ConnectionState.waiting;
              final hasFriends = allFriends.isNotEmpty;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        _squareIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Bạn bè',
                            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
                          ),
                        ),
                        _squareIconButton(
                          icon: Icons.person_add_alt_outlined,
                          onTap: _openAddFriendPage,
                        ),
                      ],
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
                                color: _pillBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.person_add_alt_1_outlined, color: _navyText, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lời mời kết bạn',
                                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    incoming.isEmpty
                                        ? 'Chưa có lời mời nào'
                                        : '${incoming.length} lời mời đang chờ bạn',
                                    style: const TextStyle(fontSize: 12.5, color: _mutedText),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: _mutedText, size: 22),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator(color: _skyBlue))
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
                          backgroundColor: _skyBlue,
                          foregroundColor: _navyText,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        onPressed: _openAddFriendPage,
                        child: Text(
                          hasFriends ? 'Thêm bạn bè' : 'Tìm kiếm bạn bè',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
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
              hintStyle: const TextStyle(color: _mutedText, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: _mutedText, size: 20),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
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
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
              ),
              Text(
                '$totalCount người',
                style: const TextStyle(fontSize: 13, color: _mutedText),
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
                  style: TextStyle(color: _mutedText, fontSize: 13.5),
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
                              const Icon(Icons.person, size: 38, color: Color(0xFF262626)),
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
                                        color: _navyText,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      f.phone.isNotEmpty ? f.phone : '@${f.nickname}',
                                      style: const TextStyle(fontSize: 12.5, color: _mutedText),
                                    ),
                                  ],
                                ),
                              ),
                              MenuAnchor(
                                alignmentOffset: const Offset(-128, 4),
                                style: MenuStyle(
                                  backgroundColor: WidgetStateProperty.all(Colors.white),
                                  elevation: WidgetStateProperty.all(8),
                                  shadowColor: WidgetStateProperty.all(const Color(0x1F182232)),
                                  padding: WidgetStateProperty.all(const EdgeInsets.all(6)),
                                  shape: WidgetStateProperty.all(
                                    RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
                                    ),
                                  ),
                                ),
                                menuChildren: [
                                  Material(
                                    color: const Color(0xFFFDF0F0),
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        Future.delayed(const Duration(milliseconds: 120), () {
                                          if (mounted) _confirmUnfriend(f);
                                        });
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.person_remove_outlined,
                                              color: Color(0xFFB8504A),
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Hủy kết bạn',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFFB8504A),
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
                                        color: _mutedText,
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
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4))],
              ),
              child: const Icon(Icons.people_outline_rounded, size: 34, color: _skyBlue),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có bạn bè nào',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: _navyText),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tìm bạn qua số điện thoại để cùng góp quỹ và chia sẻ chi tiêu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _mutedText, height: 1.4),
            ),
          ],
        ),
      ),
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