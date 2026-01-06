part of 'feed_bloc.dart';

abstract class FeedEvent extends Equatable {
  const FeedEvent();

  @override
  List<Object?> get props => [];
}

class FeedStarted extends FeedEvent {}

class FeedRefreshed extends FeedEvent {}

class FeedNextPageRequested extends FeedEvent {}

class PostLikeToggled extends FeedEvent {
  final String postId;
  final bool liked;

  const PostLikeToggled({
    required this.postId,
    required this.liked,
  });

  @override
  List<Object?> get props => [postId, liked];
}

class PostRepostToggled extends FeedEvent {
  final String postId;
  final bool reposted;

  const PostRepostToggled({
    required this.postId,
    required this.reposted,
  });

  @override
  List<Object?> get props => [postId, reposted];
}

class OptimisticUpdateReverted extends FeedEvent {
  final String postId;

  const OptimisticUpdateReverted({required this.postId});

  @override
  List<Object?> get props => [postId];
}

class PostRefreshed extends FeedEvent {
  final String postId;

  const PostRefreshed({required this.postId});

  @override
  List<Object?> get props => [postId];
}
