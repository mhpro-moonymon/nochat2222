import 'user.dart';

class Message {
  final int id;
  final int senderId;
  final int receiverId;
  final String message;
  final String status; // sent, delivered, read
  final DateTime createdAt;
  final DateTime updatedAt;
  final User? sender;
  final User? receiver;
  final bool isEdited;
  final bool isDeletedForSender;
  final bool isDeletedForReceiver;
  final bool isDeletedForEveryone;
  final String? originalMessage;
  final DateTime? editedAt;

  Message({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.sender,
    this.receiver,
    this.isEdited = false,
    this.isDeletedForSender = false,
    this.isDeletedForReceiver = false,
    this.isDeletedForEveryone = false,
    this.originalMessage,
    this.editedAt,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    print('Message.fromJson: Parsing message with keys: ${json.keys.toList()}');
    print('Message.fromJson: Sender data: ${json['sender']}');
    print('Message.fromJson: Receiver data: ${json['receiver']}');

    return Message(
      id: int.tryParse(json['id'].toString()) ?? 0,
      senderId: int.tryParse(json['sender_id'].toString()) ?? 0,
      receiverId: int.tryParse(json['receiver_id'].toString()) ?? 0,
      message: json['message'] ?? '',
      status: json['status'] ?? 'sent',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      sender: json['sender'] != null ? User.fromJson(json['sender']) : null,
      receiver: json['receiver'] != null
          ? User.fromJson(json['receiver'])
          : null,
      isEdited: json['is_edited'] == true,
      isDeletedForSender: json['is_deleted_for_sender'] == true,
      isDeletedForReceiver: json['is_deleted_for_receiver'] == true,
      isDeletedForEveryone: json['is_deleted_for_everyone'] == true,
      originalMessage: json['original_message'],
      editedAt: json['edited_at'] != null
          ? DateTime.parse(json['edited_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'message': message,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'sender': sender?.toJson(),
      'receiver': receiver?.toJson(),
      'is_edited': isEdited,
      'is_deleted_for_sender': isDeletedForSender,
      'is_deleted_for_receiver': isDeletedForReceiver,
      'is_deleted_for_everyone': isDeletedForEveryone,
      'original_message': originalMessage,
      'edited_at': editedAt?.toIso8601String(),
    };
  }

  Message copyWith({
    int? id,
    int? senderId,
    int? receiverId,
    String? message,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    User? sender,
    User? receiver,
    bool? isEdited,
    bool? isDeletedForSender,
    bool? isDeletedForReceiver,
    bool? isDeletedForEveryone,
    String? originalMessage,
    DateTime? editedAt,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sender: sender ?? this.sender,
      receiver: receiver ?? this.receiver,
      isEdited: isEdited ?? this.isEdited,
      isDeletedForSender: isDeletedForSender ?? this.isDeletedForSender,
      isDeletedForReceiver: isDeletedForReceiver ?? this.isDeletedForReceiver,
      isDeletedForEveryone: isDeletedForEveryone ?? this.isDeletedForEveryone,
      originalMessage: originalMessage ?? this.originalMessage,
      editedAt: editedAt ?? this.editedAt,
    );
  }
}
