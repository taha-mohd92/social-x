part of 'post_detail_bloc.dart';

abstract class PostDetailEvent extends Equatable {
  const PostDetailEvent();

  @override
  List<Object?> get props => [];
}

class PostDetailLoaded extends PostDetailEvent {
  final String postId;

  const PostDetailLoaded({required this.postId});

  @override
  List<Object?> get props => [postId];
}

class RepliesLoaded extends PostDetailEvent {
  final String postId;

  const RepliesLoaded({required this.postId});

  @override
  List<Object?> get props => [postId];
}

class ReplyAdded extends PostDetailEvent {
  final String postId;
  final String content;

  const ReplyAdded({
    required this.postId,
    required this.content,
  });

  @override
  List<Object?> get props => [postId, content];
}

class PostDetailRefreshed extends PostDetailEvent {
  final String postId;

  const PostDetailRefreshed({required this.postId});

  @override
  List<Object?> get props => [postId];
}

class PostDetailLikeToggled extends PostDetailEvent {
  final String postId;
  final bool liked;

  const PostDetailLikeToggled({
    required this.postId,
    required this.liked,
  });

  @override
  List<Object?> get props => [postId, liked];
}

class PostDetailRepostToggled extends PostDetailEvent {
  final String postId;
  final bool reposted;

  const PostDetailRepostToggled({
    required this.postId,
    required this.reposted,
  });

  @override
  List<Object?> get props => [postId, reposted];
}
