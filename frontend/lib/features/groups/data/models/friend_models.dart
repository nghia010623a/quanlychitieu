import '../../../../core/utils/app_date_time.dart';

class FriendUserModel {
  final int userId;
  final String fullName;
  final String nickname;
  final String email;
  final String phone;
  final String relationStatus; // 'FRIEND', 'SENT', 'RECEIVED', 'NONE'

  FriendUserModel({
    required this.userId,
    required this.fullName,
    required this.nickname,
    this.email = '',
    this.phone = '',
    this.relationStatus = 'FRIEND',
  });

  factory FriendUserModel.fromJson(Map<String, dynamic> json) {
    return FriendUserModel(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      fullName: (json['fullName'] ?? '').toString(),
      nickname: (json['nickname'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      relationStatus: (json['relationStatus'] ?? 'NONE').toString(),
    );
  }
}

class FriendRequestModel {
  final int requestId;
  final int userId;
  final String fullName;
  final String nickname;
  final String status; // 'PENDING', 'ACCEPTED', 'DECLINED', 'CANCELLED'
  final DateTime createdAt;

  FriendRequestModel({
    required this.requestId,
    this.userId = 0,
    required this.fullName,
    required this.nickname,
    this.status = 'PENDING',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get timeText {
    final dayLabel = AppDateTime.formatRelativeDay(createdAt);
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '$dayLabel · $hour:$minute';
  }

  factory FriendRequestModel.fromJson(Map<String, dynamic> json) {
    return FriendRequestModel(
      requestId: (json['requestId'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      fullName: (json['fullName'] ?? '').toString(),
      nickname: (json['nickname'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}