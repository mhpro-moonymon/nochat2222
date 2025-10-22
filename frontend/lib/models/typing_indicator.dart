class TypingIndicator {
  final int userId;
  final String userName;
  final String userNickname;
  final bool isTyping;
  final DateTime timestamp;

  TypingIndicator({
    required this.userId,
    required this.userName,
    required this.userNickname,
    required this.isTyping,
    required this.timestamp,
  });

  factory TypingIndicator.fromJson(Map<String, dynamic> json) {
    return TypingIndicator(
      userId: int.tryParse(json['user_id'].toString()) ?? 0,
      userName: json['user_name'] ?? '',
      userNickname: json['user_nickname'] ?? '',
      isTyping: json['is_typing'] == true,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'user_name': userName,
      'user_nickname': userNickname,
      'is_typing': isTyping,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  TypingIndicator copyWith({
    int? userId,
    String? userName,
    String? userNickname,
    bool? isTyping,
    DateTime? timestamp,
  }) {
    return TypingIndicator(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userNickname: userNickname ?? this.userNickname,
      isTyping: isTyping ?? this.isTyping,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() {
    return 'TypingIndicator(userId: $userId, userName: $userName, isTyping: $isTyping, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TypingIndicator &&
        other.userId == userId &&
        other.isTyping == isTyping;
  }

  @override
  int get hashCode => userId.hashCode ^ isTyping.hashCode;
}
