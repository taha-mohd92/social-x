import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';
import 'user_model.dart';

part 'reply_model.g.dart';

// reply model - similar to post but simpler
@HiveType(typeId: 2)
class ReplyModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String postId;

  @HiveField(2)
  final UserModel author;

  @HiveField(3)
  final String content;

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final int likeCount;

  @HiveField(6)
  final bool isLikedByCurrentUser;

  // for optimistic updates - shows immediately while waiting for API
  @HiveField(7)
  final bool isPending;

  const ReplyModel({
    required this.id,
    required this.postId,
    required this.author,
    required this.content,
    required this.createdAt,
    this.likeCount = 0,
    this.isLikedByCurrentUser = false,
    this.isPending = false,
  });

  factory ReplyModel.fromJson(Map<String, dynamic> json) {
    return ReplyModel(
      id: json['id'] as String,
      postId: json['postId'] as String,
      author: UserModel.fromJson(json['author'] as Map<String, dynamic>),
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      likeCount: json['likeCount'] as int? ?? 0,
      isLikedByCurrentUser: json['isLikedByCurrentUser'] as bool? ?? false,
      isPending: json['isPending'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'author': author.toJson(),
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'likeCount': likeCount,
      'isLikedByCurrentUser': isLikedByCurrentUser,
      'isPending': isPending,
    };
  }

  ReplyModel copyWith({
    String? id,
    String? postId,
    UserModel? author,
    String? content,
    DateTime? createdAt,
    int? likeCount,
    bool? isLikedByCurrentUser,
    bool? isPending,
  }) {
    return ReplyModel(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      author: author ?? this.author,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLikedByCurrentUser: isLikedByCurrentUser ?? this.isLikedByCurrentUser,
      isPending: isPending ?? this.isPending,
    );
  }

  @override
  List<Object?> get props => [
        id,
        postId,
        author,
        content,
        createdAt,
        likeCount,
        isLikedByCurrentUser,
        isPending,
      ];
}
