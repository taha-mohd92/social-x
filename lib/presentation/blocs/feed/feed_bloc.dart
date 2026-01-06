import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/post_model.dart';
import '../../../data/repositories/post_repository.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/logger.dart';

part 'feed_event.dart';
part 'feed_state.dart';

// Main feed bloc - handles all the feed logic
// manages pagination, refresh, and optimistic updates
class FeedBloc extends Bloc<FeedEvent, FeedState> {
  final PostRepository _repository;
  final _uuid = const Uuid();

  // keep track of active requests so we can cancel them if needed
  final Map<String, String> _activeRequests = {};

  FeedBloc({required PostRepository repository})
      : _repository = repository,
        super(const FeedState()) {
    on<FeedStarted>(_onFeedStarted);
    on<FeedRefreshed>(_onFeedRefreshed);
    on<FeedNextPageRequested>(_onFeedNextPageRequested);
    on<PostLikeToggled>(_onPostLikeToggled);
    on<PostRepostToggled>(_onPostRepostToggled);
    on<OptimisticUpdateReverted>(_onOptimisticUpdateReverted);
    on<PostRefreshed>(_onPostRefreshed);
  }

  Future<void> _onFeedStarted(
    FeedStarted event,
    Emitter<FeedState> emit,
  ) async {
    AppLogger.info('Feed started');
    AppLogger.startTimer('initial_load');

    emit(state.copyWith(status: FeedStatus.loading));

    try {
      final isOffline = !await _repository.isOnline;
      final requestId = _uuid.v4();
      _activeRequests['initial'] = requestId;

      final posts = await _repository.fetchPosts(
        page: 0,
        requestId: requestId,
      );

      _activeRequests.remove('initial');
      AppLogger.endTimer('initial_load');

      emit(state.copyWith(
        status: FeedStatus.success,
        posts: posts,
        currentPage: 0,
        hasReachedMax: posts.length < AppConstants.postsPerPage,
        isOffline: isOffline,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to load initial feed', e, stackTrace);
      _activeRequests.remove('initial');

      emit(state.copyWith(
        status: FeedStatus.failure,
        errorMessage: 'Failed to load feed. Please try again.',
        isOffline: !await _repository.isOnline,
      ));
    }
  }

  Future<void> _onFeedRefreshed(
    FeedRefreshed event,
    Emitter<FeedState> emit,
  ) async {
    AppLogger.logUserAction('pullToRefresh');

    try {
      final requestId = _uuid.v4();
      _activeRequests['refresh'] = requestId;

      final posts = await _repository.fetchPosts(
        page: 0,
        forceRefresh: true,
        requestId: requestId,
      );

      _activeRequests.remove('refresh');

      // dedupe the posts to avoid showing duplicates
      final newPosts = _deduplicatePosts(posts);

      emit(state.copyWith(
        status: FeedStatus.success,
        posts: newPosts,
        currentPage: 0,
        hasReachedMax: posts.length < AppConstants.postsPerPage,
        isOffline: false,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to refresh feed', e, stackTrace);
      _activeRequests.remove('refresh');

      // if refresh fails, just keep showing what we have
      emit(state.copyWith(
        status: FeedStatus.failure,
        errorMessage: 'Failed to refresh. Showing cached content.',
        isOffline: !await _repository.isOnline,
      ));
    }
  }

  Future<void> _onFeedNextPageRequested(
    FeedNextPageRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state.hasReachedMax) return;

    AppLogger.info('Loading next page: ${state.currentPage + 1}');
    emit(state.copyWith(status: FeedStatus.loadingMore));

    try {
      final nextPage = state.currentPage + 1;
      final requestId = _uuid.v4();
      _activeRequests['page_$nextPage'] = requestId;

      final newPosts = await _repository.fetchPosts(
        page: nextPage,
        requestId: requestId,
      );

      _activeRequests.remove('page_$nextPage');

      // merge old and new posts, then remove any dupes
      final allPosts = [...state.posts, ...newPosts];
      final deduplicatedPosts = _deduplicatePosts(allPosts);

      emit(state.copyWith(
        status: FeedStatus.success,
        posts: deduplicatedPosts,
        currentPage: nextPage,
        hasReachedMax: newPosts.length < AppConstants.postsPerPage,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to load next page', e, stackTrace);
      _activeRequests.remove('page_${state.currentPage + 1}');

      emit(state.copyWith(
        status: FeedStatus.failure,
        errorMessage: 'Failed to load more posts',
      ));
    }
  }

  Future<void> _onPostLikeToggled(
    PostLikeToggled event,
    Emitter<FeedState> emit,
  ) async {
    // Store original state before optimistic update
    final originalPost = state.posts.firstWhere((p) => p.id == event.postId);
    final updatedOptimisticUpdates =
        Map<String, PostModel>.from(state.optimisticUpdates);
    updatedOptimisticUpdates[event.postId] = originalPost;

    // Apply optimistic update immediately
    final optimisticPosts = state.posts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(
          isLikedByCurrentUser: event.liked,
          likeCount: event.liked ? post.likeCount + 1 : post.likeCount - 1,
          hasOptimisticError: false,
        );
      }
      return post;
    }).toList();

    emit(state.copyWith(
      posts: optimisticPosts,
      optimisticUpdates: updatedOptimisticUpdates,
    ));

    try {
      final requestId = _uuid.v4();
      _activeRequests['like_${event.postId}'] = requestId;

      await _repository.toggleLike(
        postId: event.postId,
        liked: event.liked,
        requestId: requestId,
      );

      _activeRequests.remove('like_${event.postId}');

      // Success: remove from optimistic updates tracking
      final clearedOptimisticUpdates =
          Map<String, PostModel>.from(state.optimisticUpdates);
      clearedOptimisticUpdates.remove(event.postId);

      emit(state.copyWith(optimisticUpdates: clearedOptimisticUpdates));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle like', e, stackTrace);
      _activeRequests.remove('like_${event.postId}');

      // Revert to original state on failure
      final revertedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          return originalPost.copyWith(hasOptimisticError: true);
        }
        return post;
      }).toList();

      final clearedOptimisticUpdates =
          Map<String, PostModel>.from(state.optimisticUpdates);
      clearedOptimisticUpdates.remove(event.postId);

      emit(state.copyWith(
        posts: revertedPosts,
        errorMessage: 'Failed to update like. Please try again.',
        optimisticUpdates: clearedOptimisticUpdates,
      ));
    }
  }

  Future<void> _onPostRepostToggled(
    PostRepostToggled event,
    Emitter<FeedState> emit,
  ) async {
    // Store original state before optimistic update
    final originalPost = state.posts.firstWhere((p) => p.id == event.postId);
    final updatedOptimisticUpdates =
        Map<String, PostModel>.from(state.optimisticUpdates);
    updatedOptimisticUpdates[event.postId] = originalPost;

    // Apply optimistic update immediately
    final optimisticPosts = state.posts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(
          isRepostedByCurrentUser: event.reposted,
          repostCount:
              event.reposted ? post.repostCount + 1 : post.repostCount - 1,
          hasOptimisticError: false,
        );
      }
      return post;
    }).toList();

    emit(state.copyWith(
      posts: optimisticPosts,
      optimisticUpdates: updatedOptimisticUpdates,
    ));

    try {
      final requestId = _uuid.v4();
      _activeRequests['repost_${event.postId}'] = requestId;

      await _repository.toggleRepost(
        postId: event.postId,
        reposted: event.reposted,
        requestId: requestId,
      );

      _activeRequests.remove('repost_${event.postId}');

      // Success: remove from optimistic updates tracking
      final clearedOptimisticUpdates =
          Map<String, PostModel>.from(state.optimisticUpdates);
      clearedOptimisticUpdates.remove(event.postId);

      emit(state.copyWith(optimisticUpdates: clearedOptimisticUpdates));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle repost', e, stackTrace);
      _activeRequests.remove('repost_${event.postId}');

      // Revert to original state on failure
      final revertedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          return originalPost.copyWith(hasOptimisticError: true);
        }
        return post;
      }).toList();

      final clearedOptimisticUpdates =
          Map<String, PostModel>.from(state.optimisticUpdates);
      clearedOptimisticUpdates.remove(event.postId);

      emit(state.copyWith(
        posts: revertedPosts,
        errorMessage: 'Failed to update repost. Please try again.',
        optimisticUpdates: clearedOptimisticUpdates,
      ));
    }
  }

  Future<void> _onOptimisticUpdateReverted(
    OptimisticUpdateReverted event,
    Emitter<FeedState> emit,
  ) async {
    // Clear error state for this post
    final clearedPosts = state.posts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(hasOptimisticError: false);
      }
      return post;
    }).toList();

    emit(state.copyWith(posts: clearedPosts));
  }

  Future<void> _onPostRefreshed(
    PostRefreshed event,
    Emitter<FeedState> emit,
  ) async {
    try {
      // Fetch the latest version of this specific post
      final updatedPost = await _repository.fetchPost(event.postId);

      // Update the post in the feed list
      final updatedPosts = state.posts.map((post) {
        if (post.id == event.postId) {
          return updatedPost;
        }
        return post;
      }).toList();

      emit(state.copyWith(posts: updatedPosts));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to refresh post ${event.postId}', e, stackTrace);
      // Silently fail - keep the existing post data
    }
  }

  /// Prevent duplicates and maintain chronological order
  List<PostModel> _deduplicatePosts(List<PostModel> posts) {
    final seen = <String>{};
    final deduplicated = <PostModel>[];

    for (final post in posts) {
      if (!seen.contains(post.id)) {
        seen.add(post.id);
        deduplicated.add(post);
      }
    }

    return deduplicated;
  }

  @override
  Future<void> close() {
    // Cancel all pending requests when bloc is disposed
    for (final requestId in _activeRequests.values) {
      _repository.cancelRequest(requestId);
    }
    _activeRequests.clear();
    return super.close();
  }
}
