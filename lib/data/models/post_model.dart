import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';
import 'user_model.dart';

part 'post_model.g.dart';

// main post model
// includes optimistic update tracking and staleness info
@HiveType(typeId: 1)
class PostModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final UserModel author;

  @HiveField(2)
  final String content;

  @HiveField(3)
  final DateTime createdAt;

  @HiveField(4)
  final int likeCount;

  @HiveField(5)
  final int repostCount;

  @HiveField(6)
  final int replyCount;

  @HiveField(7)
  final bool isLikedByCurrentUser;

  @HiveField(8)
  final bool isRepostedByCurrentUser;

  @HiveField(9)
  final String? imageUrl;

  // For tracking optimistic updates that failed
  @HiveField(10)
  final bool hasOptimisticError;

  // For tracking when the post was last updated (helps with staleness)
  @HiveField(11)
  final DateTime? lastUpdated;

  const PostModel({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
    this.likeCount = 0,
    this.repostCount = 0,
    this.replyCount = 0,
    this.isLikedByCurrentUser = false,
    this.isRepostedByCurrentUser = false,
    this.imageUrl,
    this.hasOptimisticError = false,
    this.lastUpdated,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: json['id'] as String,
      author: UserModel.fromJson(json['author'] as Map<String, dynamic>),
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      likeCount: json['likeCount'] as int? ?? 0,
      repostCount: json['repostCount'] as int? ?? 0,
      replyCount: json['replyCount'] as int? ?? 0,
      isLikedByCurrentUser: json['isLikedByCurrentUser'] as bool? ?? false,
      isRepostedByCurrentUser:
          json['isRepostedByCurrentUser'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String?,
      hasOptimisticError: json['hasOptimisticError'] as bool? ?? false,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author': author.toJson(),
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'likeCount': likeCount,
      'repostCount': repostCount,
      'replyCount': replyCount,
      'isLikedByCurrentUser': isLikedByCurrentUser,
      'isRepostedByCurrentUser': isRepostedByCurrentUser,
      'imageUrl': imageUrl,
      'hasOptimisticError': hasOptimisticError,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  PostModel copyWith({
    String? id,
    UserModel? author,
    String? content,
    DateTime? createdAt,
    int? likeCount,
    int? repostCount,
    int? replyCount,
    bool? isLikedByCurrentUser,
    bool? isRepostedByCurrentUser,
    String? imageUrl,
    bool? hasOptimisticError,
    DateTime? lastUpdated,
  }) {
    return PostModel(
      id: id ?? this.id,
      author: author ?? this.author,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      repostCount: repostCount ?? this.repostCount,
      replyCount: replyCount ?? this.replyCount,
      isLikedByCurrentUser: isLikedByCurrentUser ?? this.isLikedByCurrentUser,
      isRepostedByCurrentUser:
          isRepostedByCurrentUser ?? this.isRepostedByCurrentUser,
      imageUrl: imageUrl ?? this.imageUrl,
      hasOptimisticError: hasOptimisticError ?? this.hasOptimisticError,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        author,
        content,
        createdAt,
        likeCount,
        repostCount,
        replyCount,
        isLikedByCurrentUser,
        isRepostedByCurrentUser,
        imageUrl,
        hasOptimisticError,
        lastUpdated,
      ];
}
