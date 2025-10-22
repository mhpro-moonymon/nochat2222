class UserPrivacySettings {
  final int id;
  final int userId;
  final int contactId;

  // My privacy settings (what I grant to the contact)
  final bool grantOnlineStatus;
  final bool grantReadReceipts;
  final bool grantDeliveryReceipts;
  final bool grantPrivateImages;

  // Their privacy settings (what they grant to me)
  final bool receiveOnlineStatus;
  final bool receiveReadReceipts;
  final bool receiveDeliveryReceipts;
  final bool receivePrivateImages;

  final DateTime createdAt;
  final DateTime updatedAt;

  UserPrivacySettings({
    required this.id,
    required this.userId,
    required this.contactId,
    required this.grantOnlineStatus,
    required this.grantReadReceipts,
    required this.grantDeliveryReceipts,
    required this.grantPrivateImages,
    required this.receiveOnlineStatus,
    required this.receiveReadReceipts,
    required this.receiveDeliveryReceipts,
    required this.receivePrivateImages,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserPrivacySettings.fromJson(Map<String, dynamic> json) {
    return UserPrivacySettings(
      id: int.tryParse(json['id'].toString()) ?? 0,
      userId: int.tryParse(json['user_id'].toString()) ?? 0,
      contactId: int.tryParse(json['contact_id'].toString()) ?? 0,
      grantOnlineStatus: json['grant_online_status'] == true,
      grantReadReceipts: json['grant_read_receipts'] == true,
      grantDeliveryReceipts: json['grant_delivery_receipts'] == true,
      grantPrivateImages: json['grant_private_images'] == true,
      receiveOnlineStatus: json['receive_online_status'] == true,
      receiveReadReceipts: json['receive_read_receipts'] == true,
      receiveDeliveryReceipts: json['receive_delivery_receipts'] == true,
      receivePrivateImages: json['receive_private_images'] == true,
      createdAt: DateTime.parse(
        json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'contact_id': contactId,
      'grant_online_status': grantOnlineStatus,
      'grant_read_receipts': grantReadReceipts,
      'grant_delivery_receipts': grantDeliveryReceipts,
      'grant_private_images': grantPrivateImages,
      'receive_online_status': receiveOnlineStatus,
      'receive_read_receipts': receiveReadReceipts,
      'receive_delivery_receipts': receiveDeliveryReceipts,
      'receive_private_images': receivePrivateImages,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  UserPrivacySettings copyWith({
    int? id,
    int? userId,
    int? contactId,
    bool? grantOnlineStatus,
    bool? grantReadReceipts,
    bool? grantDeliveryReceipts,
    bool? grantPrivateImages,
    bool? receiveOnlineStatus,
    bool? receiveReadReceipts,
    bool? receiveDeliveryReceipts,
    bool? receivePrivateImages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserPrivacySettings(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      contactId: contactId ?? this.contactId,
      grantOnlineStatus: grantOnlineStatus ?? this.grantOnlineStatus,
      grantReadReceipts: grantReadReceipts ?? this.grantReadReceipts,
      grantDeliveryReceipts:
          grantDeliveryReceipts ?? this.grantDeliveryReceipts,
      grantPrivateImages: grantPrivateImages ?? this.grantPrivateImages,
      receiveOnlineStatus: receiveOnlineStatus ?? this.receiveOnlineStatus,
      receiveReadReceipts: receiveReadReceipts ?? this.receiveReadReceipts,
      receiveDeliveryReceipts:
          receiveDeliveryReceipts ?? this.receiveDeliveryReceipts,
      receivePrivateImages: receivePrivateImages ?? this.receivePrivateImages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'UserPrivacySettings(id: $id, userId: $userId, contactId: $contactId, grantOnlineStatus: $grantOnlineStatus, grantReadReceipts: $grantReadReceipts, grantDeliveryReceipts: $grantDeliveryReceipts, grantPrivateImages: $grantPrivateImages, receiveOnlineStatus: $receiveOnlineStatus, receiveReadReceipts: $receiveReadReceipts, receiveDeliveryReceipts: $receiveDeliveryReceipts, receivePrivateImages: $receivePrivateImages)';
  }
}
