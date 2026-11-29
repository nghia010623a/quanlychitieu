import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/auth_session.dart';
import '../../data/datasources/friend_remote_data_source.dart';
import '../../data/models/friend_models.dart';
import '../widgets/keepoo_background.dart';

class _RecentSearchItem {
  final String phone;
  final String subtitle;

  const _RecentSearchItem({required this.phone, required this.subtitle});
}

class AddFriendPage extends StatefulWidget {
  const AddFriendPage({super.key, this.friendDataSource});

  final FriendRemoteDataSource? friendDataSource;

  @override
  State<AddFriendPage> createState() => _AddFriendPageState();
}

class _AddFriendPageState extends State<AddFriendPage> {
  late final FriendRemoteDataSource _friendDataSource;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static final List<_RecentSearchItem> _recentSearches = [];

  FriendUserModel? _foundUser;
  bool _isSearching = false;
  bool _isSending = false;
  bool _showSuccessBanner = false;

  static const Color _navyText = Color(0xFF182232);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _skyBlue = Color(0xFF8AB8EB);
  static const Color _pillBg = Color(0xFFE8F1FC);
  static const Color _disabledBtn = Color(0xFFC8D2DF);
  static const Color _greenText = Color(0xFF2E8B57);
  static const Color _greenBg = Color(0xFFE6F6EC);

  String get _normalizedQuery => _searchCtrl.text.replaceAll(RegExp(r'\s+'), '');

  @override
  void initState() {
    super.initState();
    _friendDataSource = widget.friendDataSource ?? FriendRemoteDataSource();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final cleanPhone = value.replaceAll(RegExp(r'\s+'), '');

    if (cleanPhone.isEmpty) {
      setState(() {
        _showSuccessBanner = false;
        _foundUser = null;
        _isSearching = false;
      });
      return;
    }

    if (cleanPhone.length < 9) {
      setState(() {
        _showSuccessBanner = false;
        _foundUser = null;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () => _performSearch(cleanPhone));
  }

  Future<void> _performSearch(String cleanPhone) async {
    setState(() {
      _isSearching = true;
      _showSuccessBanner = false;
    });
    try {
      final results = await _friendDataSource.searchByPhone(cleanPhone);
      if (!mounted) return;
      final matched = results.isNotEmpty ? results.first : null;
      setState(() {
        _foundUser = matched;
      });
      _saveRecentSearch(cleanPhone, matched?.fullName ?? 'Không có kết quả');
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Lỗi tìm kiếm người dùng';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _saveRecentSearch(String phone, String subtitle) {
    _recentSearches.removeWhere((item) => item.phone == phone);
    _recentSearches.insert(0, _RecentSearchItem(phone: phone, subtitle: subtitle));
    if (_recentSearches.length > 5) {
      _recentSearches.removeLast();
    }
  }

  void _fillRecentSearch(String phone) {
    _searchCtrl.text = phone;
    _searchCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: _searchCtrl.text.length),
    );
    _performSearch(phone.replaceAll(RegExp(r'\s+'), ''));
  }

  Future<void> _sendFriendRequest() async {
    final target = _foundUser;
    if (target == null || _isSending) return;
    setState(() => _isSending = true);
    try {
      await _friendDataSource.sendRequest(target.userId);
      if (!mounted) return;
      setState(() {
        _foundUser = FriendUserModel(
          userId: target.userId,
          fullName: target.fullName,
          nickname: target.nickname,
          email: target.email,
          phone: target.phone,
          relationStatus: 'SENT',
        );
      });
      _triggerSuccessToast();
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Không thể gửi lời mời kết bạn';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB8504A)),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _triggerSuccessToast() {
    setState(() => _showSuccessBanner = true);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showSuccessBanner = false);
      }
    });
  }

  void _copyInviteLink() {
    final nickname = AuthSession.instance.currentUser?.nickname ?? 'keepoo';
    Clipboard.setData(ClipboardData(text: 'https://keepoo.app/invite/$nickname'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép liên kết mời bạn bè')),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _normalizedQuery.isNotEmpty;

    return Scaffold(
      body: KeepooBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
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
                          'Thêm bạn bè',
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _navyText),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      onSubmitted: (v) => _performSearch(v.replaceAll(RegExp(r'\s+'), '')),
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _navyText),
                      decoration: InputDecoration(
                        hintText: 'Nhập số điện thoại để tìm bạn',
                        hintStyle: const TextStyle(color: _mutedText, fontSize: 14, fontWeight: FontWeight.normal),
                        prefixIcon: const Icon(Icons.search_rounded, color: _mutedText, size: 20),
                        suffixIcon: hasQuery
                            ? IconButton(
                          icon: const Icon(Icons.close_rounded, color: _mutedText, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: hasQuery ? _buildSearchResultSection() : _buildDefaultDiscoverySection(),
                    ),
                  ),
                ],
              ),

              if (_showSuccessBanner)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: _greenBg,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(color: Color(0x141E293B), blurRadius: 12, offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_rounded, color: _greenText, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Đã gửi lời mời kết bạn thành công',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _greenText),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultDiscoverySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_recentSearches.isNotEmpty) ...[
          const Text(
            'Tìm gần đây',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: _cardDecoration(),
            child: Column(
              children: List.generate(_recentSearches.length, (i) {
                final item = _recentSearches[i];
                return Column(
                  children: [
                    if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F6)),
                    InkWell(
                      onTap: () => _fillRecentSearch(item.phone),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(color: _pillBg, borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.access_time_rounded, color: _mutedText, size: 19),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.phone,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _navyText),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.subtitle,
                                    style: const TextStyle(fontSize: 12, color: _mutedText),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: _mutedText, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
        ],

        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: _pillBg, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.link_rounded, color: _navyText, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mời bạn qua liên kết',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _navyText),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Chia sẻ lời mời ngoài ứng dụng',
                      style: TextStyle(fontSize: 12, color: _mutedText),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _skyBlue,
                  foregroundColor: _navyText,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _copyInviteLink,
                child: const Text('Sao chép', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),
        _buildPrivacyHint(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSearchResultSection() {
    if (_isSearching) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: _skyBlue)),
      );
    }

    String buttonText = 'Gửi lời mời kết bạn';
    bool canSend = true;
    if (_foundUser != null) {
      switch (_foundUser!.relationStatus) {
        case 'FRIEND':
          buttonText = 'Đã là bạn bè';
          canSend = false;
          break;
        case 'SENT':
          buttonText = 'Đã gửi lời mời';
          canSend = false;
          break;
        case 'RECEIVED':
          buttonText = 'Người này đã gửi lời mời cho bạn';
          canSend = false;
          break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kết quả tìm kiếm',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _navyText),
        ),
        const SizedBox(height: 12),
        if (_foundUser == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                const Icon(Icons.search_off_rounded, size: 36, color: _mutedText),
                const SizedBox(height: 8),
                Text(
                  _normalizedQuery.length < 9
                      ? 'Nhập đầy đủ số điện thoại (ít nhất 9 số)'
                      : 'Không tìm thấy người dùng với số điện thoại này',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: _mutedText),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, size: 42, color: Color(0xFF262626)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _foundUser!.fullName,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: _navyText),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _foundUser!.phone,
                            style: const TextStyle(fontSize: 13, color: _mutedText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !canSend ? _disabledBtn : _skyBlue,
                      foregroundColor: !canSend ? _mutedText : _navyText,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
                    ),
                    onPressed: (!canSend || _isSending) ? null : _sendFriendRequest,
                    child: _isSending
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _navyText),
                    )
                        : Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: !canSend ? _mutedText : _navyText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        _buildPrivacyHint(),
      ],
    );
  }

  Widget _buildPrivacyHint() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: _mutedText),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'Kết nối chỉ được tạo sau khi người nhận đồng ý.',
            style: TextStyle(fontSize: 12, color: _mutedText),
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