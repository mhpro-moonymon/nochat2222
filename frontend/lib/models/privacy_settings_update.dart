import 'user_privacy_settings.dart';

class PrivacySettingsUpdate {
  final int userId;
  final int contactId;
  final UserPrivacySettings privacySettings;
  final DateTime timestamp;

  PrivacySettingsUpdate({
    required this.userId,
    required this.contactId,
    required this.privacySettings,
    required this.timestamp,
  });

  factory PrivacySettingsUpdate.fromJson(Map<String, dynamic> json) {
    return PrivacySettingsUpdate(
      userId: int.tryParse(json['user_id'].toString()) ?? 0,
      contactId: int.tryParse(json['contact_id'].toString()) ?? 0,
      privacySettings: UserPrivacySettings.fromJson(json['privacy_settings']),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'contact_id': contactId,
      'privacy_settings': privacySettings.toJson(),
      'timestamp': timestamp.toIso8601String(),
    };
  }

  PrivacySettingsUpdate copyWith({
    int? userId,
    int? contactId,
    UserPrivacySettings? privacySettings,
    DateTime? timestamp,
  }) {
    return PrivacySettingsUpdate(
      userId: userId ?? this.userId,
      contactId: contactId ?? this.contactId,
      privacySettings: privacySettings ?? this.privacySettings,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
