import '../../../../core/utils/app_date_time.dart';

class FinanceGroupModel {
  final int groupId;
  final int walletId;
  final String groupName;
  final String? purpose;
  final String categoryName;
  final int memberCount;
  final double balance;
  final double targetAmount;
  final DateTime? deadline;
  final String status;
  final String myRole;
  final DateTime? createdAt;
  final List<GroupMemberModel> members;

  FinanceGroupModel({
    required this.groupId,
    required this.walletId,
    required this.groupName,
    this.purpose,
    this.categoryName = 'Quỹ chung',
    this.memberCount = 1,
    required this.balance,
    this.targetAmount = 0,
    this.deadline,
    this.status = 'ACTIVE',
    required this.myRole,
    this.createdAt,
    this.members = const [],
  });

  double get progress {
    if (targetAmount <= 0) return balance > 0 ? 1.0 : 0.0;
    return (balance / targetAmount).clamp(0.0, 1.0);
  }

  int get progressPercent => (progress * 100).round();

  factory FinanceGroupModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List?;
    return FinanceGroupModel(
      groupId: (json['groupId'] as num?)?.toInt() ?? 0,
      walletId: (json['walletId'] as num?)?.toInt() ?? 0,
      groupName: (json['groupName'] ?? '').toString(),
      purpose: json['purpose']?.toString(),
      categoryName: (json['categoryName'] ?? 'Quỹ chung').toString(),
      memberCount:
          (json['memberCount'] as num?)?.toInt() ?? (rawMembers?.length ?? 1),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 0.0,
      deadline: json['deadline'] != null
          ? DateTime.tryParse(json['deadline'].toString())
          : null,
      status: (json['status'] ?? 'ACTIVE').toString(),
      myRole: (json['myRole'] ?? 'MEMBER').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      members: rawMembers != null
          ? rawMembers
                .map(
                  (e) => GroupMemberModel.fromJson(e as Map<String, dynamic>),
                )
                .toList()
          : const [],
    );
  }
}

class GroupMemberModel {
  final int userId;
  final String fullName;
  final String nickname;
  final String phone;
  final String role;
  final String status;
  final DateTime? joinedAt;
  final double contributedAmount;

  GroupMemberModel({
    required this.userId,
    required this.fullName,
    required this.nickname,
    this.phone = '',
    required this.role,
    required this.status,
    this.joinedAt,
    this.contributedAmount = 0,
  });

  String get invitedTimeText {
    if (joinedAt == null) return 'Đang chờ phản hồi';
    return 'Đã mời ${AppDateTime.formatRelativeDay(joinedAt!)} · chờ chấp nhận';
  }

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      fullName: (json['fullName'] ?? '').toString(),
      nickname: (json['nickname'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: (json['role'] ?? 'MEMBER').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      joinedAt: json['joinedAt'] != null
          ? DateTime.tryParse(json['joinedAt'].toString())
          : null,
      contributedAmount: (json['contributedAmount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class GroupMemberListModel {
  final String myRole;
  final List<GroupMemberModel> members;
  final List<GroupMemberModel> pendingInvites;

  const GroupMemberListModel({
    required this.myRole,
    required this.members,
    required this.pendingInvites,
  });

  factory GroupMemberListModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = (json['members'] as List?) ?? const [];
    final rawPending = (json['pendingInvites'] as List?) ?? const [];
    return GroupMemberListModel(
      myRole: (json['myRole'] ?? 'MEMBER').toString(),
      members: rawMembers
          .map((e) => GroupMemberModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      pendingInvites: rawPending
          .map((e) => GroupMemberModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class GroupContributionModel {
  final int transactionId;
  final String transactionCode;
  final int userId;
  final String contributorName;
  final String nickname;
  final double amount;
  final String? description;
  final String status;
  final String transactionType;
  final double? newPersonalBalance;
  final double? newGroupBalance;
  final DateTime transactionTime;

  GroupContributionModel({
    required this.transactionId,
    required this.transactionCode,
    this.userId = 0,
    required this.contributorName,
    this.nickname = '',
    required this.amount,
    this.description,
    this.status = 'SUCCESS',
    this.transactionType = 'GROUP_CONTRIBUTION',
    this.newPersonalBalance,
    this.newGroupBalance,
    required this.transactionTime,
  });

  factory GroupContributionModel.fromJson(Map<String, dynamic> json) {
    return GroupContributionModel(
      transactionId: (json['transactionId'] as num?)?.toInt() ?? 0,
      transactionCode: (json['transactionCode'] ?? '').toString(),
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      contributorName: (json['contributorName'] ?? '').toString(),
      nickname: (json['nickname'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      description: json['description']?.toString(),
      status: (json['status'] ?? 'SUCCESS').toString(),
      transactionType: (json['transactionType'] ?? 'GROUP_CONTRIBUTION')
          .toString(),
      newPersonalBalance: (json['newPersonalBalance'] as num?)?.toDouble(),
      newGroupBalance: (json['newGroupBalance'] as num?)?.toDouble(),
      transactionTime:
          DateTime.tryParse(json['transactionTime']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class GroupInviteModel {
  final int groupId;
  final String groupName;
  final String? purpose;
  final double balance;
  final String currency;
  final int memberCount;
  final int? invitedByUserId;
  final String invitedByName;
  final String? invitedByNickname;
  final DateTime? invitedAt;

  const GroupInviteModel({
    required this.groupId,
    required this.groupName,
    this.purpose,
    required this.balance,
    this.currency = 'VND',
    required this.memberCount,
    this.invitedByUserId,
    required this.invitedByName,
    this.invitedByNickname,
    this.invitedAt,
  });

  factory GroupInviteModel.fromJson(Map<String, dynamic> json) {
    return GroupInviteModel(
      groupId: (json['groupId'] as num?)?.toInt() ?? 0,
      groupName: (json['groupName'] ?? '').toString(),
      purpose: json['purpose']?.toString(),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'VND').toString(),
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 1,
      invitedByUserId: (json['invitedByUserId'] as num?)?.toInt(),
      invitedByName: (json['invitedByName'] ?? 'Thành viên nhóm').toString(),
      invitedByNickname: json['invitedByNickname']?.toString(),
      invitedAt: json['invitedAt'] != null
          ? DateTime.tryParse(json['invitedAt'].toString())
          : null,
    );
  }
}

class PersonalWalletOptionModel {
  final int walletId;
  final String walletName;
  final double balance;
  final String currency;

  const PersonalWalletOptionModel({
    required this.walletId,
    required this.walletName,
    required this.balance,
    this.currency = 'VND',
  });

  factory PersonalWalletOptionModel.fromJson(Map<String, dynamic> json) {
    return PersonalWalletOptionModel(
      walletId:
          (json['walletId'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      walletName: (json['walletName'] ?? json['name'] ?? 'Ví cá nhân')
          .toString(),
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'VND').toString(),
    );
  }
}
