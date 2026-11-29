import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../widgets/keepoo_background.dart';

class FriendRequestsPage extends StatefulWidget {
  const FriendRequestsPage({super.key, this.friendDataSource});

  final FriendRemoteDataSource? friendDataSource;

  @override
  State<FriendRequestsPage> createState() => _FriendRequestsPageState();
}

class _FriendRequestsPageState extends State<FriendRequestsPage> {
  late final FriendRemoteDataSource _friendDataSource;
  int _selectedTab = 0; // 0: Đã nhận, 1: Đã gửi
  late Future<List<dynamic>> _requestsFuture;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _pillBg = Color(0xFFE8F1FC);

  @override
  void initState() {
    super.initState();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
    _reload();
  }

  void _reload() {
    setState(() {
      _requestsFuture = Future.wait([
        _friendDataSource.getIncomingRequests(),
        _friendDataSource.getOutgoingRequests(),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: _requestsFuture,
            builder: (context, snapshot) {
              final incoming = (snapshot.data?[0] as List<FriendRequestModel>?) ?? [];
              final outgoing = (snapshot.data?[1] as List<FriendRequestModel>?) ?? [];

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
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
                        const Text(
                          'Lời mời kết bạn',
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(color: Color(0x081E293B), blurRadius: 12, offset: Offset(0, 3)),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildSegmentTab(
                            index: 0,
                            label: 'Đã nhận (${incoming.length})',
                          ),
                          _buildSegmentTab(
                            index: 1,
                            label: 'Đã gửi (${outgoing.length})',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator(color: _skyBlue))
                        : RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _selectedTab == 0
                            ? _buildIncomingList(incoming)
                            : _buildOutgoingList(outgoing),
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

  Widget _buildSegmentTab({required int index, required String label}) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? _skyBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? _navyText : _mutedText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingList(List<FriendRequestModel> list) {
    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: _cardDecoration(),
        child: const Text(
          'Bạn chưa có lời mời kết bạn nào.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: _mutedText),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...list.map(
              (req) => Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, size: 40, color: Color(0xFF262626)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.fullName,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _navyText),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Muốn kết bạn · ${req.timeText}',
                            style: const TextStyle(fontSize: 12.5, color: _mutedText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _skyBlue,
                            foregroundColor: _navyText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () async {
                            try {
                              await _friendDataSource.respondIncoming(req.requestId, true);
                              _reload();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Đã trở thành bạn bè với ${req.fullName}')),
                                );
                              }
                            } catch (e) {
                              _showError(e);
                            }
                          },
                          child: const Text('Chấp nhận', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _pillBg,
                            foregroundColor: _navyText,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () async {
                            try {
                              await _friendDataSource.respondIncoming(req.requestId, false);
                              _reload();
                            } catch (e) {
                              _showError(e);
                            }
                          },
                          child: const Text('Từ chối', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        _buildInfoHint('Hai bên chỉ trở thành bạn bè khi bạn chấp nhận lời mời.'),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildOutgoingList(List<FriendRequestModel> list) {
    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: _cardDecoration(),
        child: const Text(
          'Bạn chưa gửi lời mời kết bạn nào.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: _mutedText),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: _cardDecoration(),
          child: Column(
            children: List.generate(list.length, (i) {
              final req = list[i];
              return Column(
                children: [
                  if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.person, size: 38, color: Color(0xFF262626)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.fullName,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Đã gửi ${req.timeText} · chờ phản hồi',
                                style: const TextStyle(fontSize: 12, color: _mutedText),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: _pillBg,
                            foregroundColor: _navyText,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () async {
                            try {
                              await _friendDataSource.cancelOutgoing(req.requestId);
                              _reload();
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Đã thu hồi lời mời gửi tới ${req.fullName}')),
                                );
                              }
                            } catch (e) {
                              _showError(e);
                            }
                          },
                          child: const Text('Thu hồi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        _buildInfoHint('Bạn có thể thu hồi lời mời trước khi người nhận phản hồi.'),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildInfoHint(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 16, color: _mutedText),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: _mutedText),
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(color: Color(0x0A1E293B), blurRadius: 16, offset: Offset(0, 4)),
      ],
    );
  }
}