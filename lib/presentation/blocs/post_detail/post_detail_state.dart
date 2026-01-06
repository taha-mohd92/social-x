part of 'post_detail_bloc.dart';

enum PostDetailStatus {
  initial,
  loading,
  success,
  failure,
}

enum RepliesStatus {
  initial,
  loading,
  success,
  failure,
  adding,
}

class PostDetailState extends Equatable {
  final PostDetailStatus postStatus;
  final RepliesStatus repliesStatus;
  final PostModel? post;
  final List<ReplyModel> replies;
  final String? errorMessage;
  final bool isOffline;

  const PostDetailState({
    this.postStatus = PostDetailStatus.initial,
    this.repliesStatus = RepliesStatus.initial,
    this.post,
    this.replies = const [],
    this.errorMessage,
    this.isOffline = false,
  });

  PostDetailState copyWith({
    PostDetailStatus? postStatus,
    RepliesStatus? repliesStatus,
    PostModel? post,
    List<ReplyModel>? replies,
    String? errorMessage,
    bool? isOffline,
  }) {
    return PostDetailState(
      postStatus: postStatus ?? this.postStatus,
      repliesStatus: repliesStatus ?? this.repliesStatus,
      post: post ?? this.post,
      replies: replies ?? this.replies,
      errorMessage: errorMessage,
      isOffline: isOffline ?? this.isOffline,
    );
  }

  @override
  List<Object?> get props => [
        postStatus,
        repliesStatus,
        post,
        replies,
        errorMessage,
        isOffline,
      ];
}
