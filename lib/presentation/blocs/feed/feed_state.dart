part of 'feed_bloc.dart';

enum FeedStatus {
  initial,
  loading,
  success,
  failure,
  loadingMore,
}

class FeedState extends Equatable {
  final FeedStatus status;
  final List<PostModel> posts;
  final bool hasReachedMax;
  final int currentPage;
  final String? errorMessage;
  final bool isOffline;
  final Map<String, PostModel>
      optimisticUpdates; // keep track of original state for rollback

  const FeedState({
    this.status = FeedStatus.initial,
    this.posts = const [],
    this.hasReachedMax = false,
    this.currentPage = 0,
    this.errorMessage,
    this.isOffline = false,
    this.optimisticUpdates = const {},
  });

  FeedState copyWith({
    FeedStatus? status,
    List<PostModel>? posts,
    bool? hasReachedMax,
    int? currentPage,
    String? errorMessage,
    bool? isOffline,
    Map<String, PostModel>? optimisticUpdates,
  }) {
    return FeedState(
      status: status ?? this.status,
      posts: posts ?? this.posts,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      errorMessage: errorMessage,
      isOffline: isOffline ?? this.isOffline,
      optimisticUpdates: optimisticUpdates ?? this.optimisticUpdates,
    );
  }

  @override
  List<Object?> get props => [
        status,
        posts,
        hasReachedMax,
        currentPage,
        errorMessage,
        isOffline,
        optimisticUpdates,
      ];
}
