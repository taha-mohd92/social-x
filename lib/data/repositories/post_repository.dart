import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/post_model.dart';
import '../models/reply_model.dart';
import '../datasources/mock_api_service.dart';
import '../datasources/cache_service.dart';
import '../../core/error/failures.dart';
import '../../core/utils/logger.dart';

// Repository layer - sits between the API and the UI
// handles all the caching logic and offline support
class PostRepository {
  final MockApiService _apiService;
  final CacheService _cacheService;
  final Connectivity _connectivity;

  PostRepository({
    required MockApiService apiService,
    required CacheService cacheService,
    Connectivity? connectivity,
  })  : _apiService = apiService,
        _cacheService = cacheService,
        _connectivity = connectivity ?? Connectivity();

  // check network connectivity
  Future<bool> get isOnline async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      return false;
    }
  }

  // this is the main fetch function
  // tries cache first, then hits the API if needed
  Future<List<PostModel>> fetchPosts({
    required int page,
    bool forceRefresh = false,
    String? requestId,
  }) async {
    AppLogger.startTimer('fetchPosts_page_$page');

    try {
      // try cache first unless we're forcing refresh
      if (!forceRefresh) {
        final cachedPosts = await _cacheService.getCachedPosts(page);
        if (cachedPosts.isNotEmpty) {
          AppLogger.info(
              'Returning ${cachedPosts.length} cached posts for page $page');

          // refresh in background if we're online - user won't notice
          if (await isOnline) {
            _refreshPostsInBackground(page, requestId);
          }

          AppLogger.endTimer('fetchPosts_page_$page');
          return cachedPosts;
        }
      }

      // no cache and offline? that's not good
      if (!await isOnline) {
        AppLogger.warning('Device offline, no cached data available');
        throw const NetworkFailure('No internet connection');
      }

      // fetch from API and cache it
      final posts = await _apiService.fetchPosts(
        page: page,
        requestId: requestId,
      );

      // save to cache
      await _cacheService.cachePosts(posts, page);

      AppLogger.endTimer('fetchPosts_page_$page');
      return posts;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch posts for page $page', e, stackTrace);

      // something went wrong, try to return stale cache
      final cachedPosts = await _cacheService.getCachedPosts(page);
      if (cachedPosts.isNotEmpty) {
        AppLogger.info('Returning stale cache after error');
        return cachedPosts;
      }

      rethrow;
    }
  }

  // refresh without blocking the UI
  void _refreshPostsInBackground(int page, String? requestId) {
    _apiService.fetchPosts(page: page, requestId: requestId).then((posts) {
      _cacheService.cachePosts(posts, page);
      AppLogger.info('Background refresh completed for page $page');
    }).catchError((e) {
      AppLogger.warning('Background refresh failed for page $page: $e');
    });
  }

  /// Fetch a single post
  Future<PostModel> fetchPost(String postId, {String? requestId}) async {
    try {
      // Try cache first
      final cachedPost = _cacheService.getCachedPost(postId);

      // If online, fetch fresh data
      if (await isOnline) {
        try {
          final post =
              await _apiService.fetchPost(postId, requestId: requestId);
          await _cacheService.updatePost(post);
          return post;
        } catch (e) {
          // Return cache on network error
          if (cachedPost != null) {
            AppLogger.warning('Network error, returning cached post');
            return cachedPost;
          }
          rethrow;
        }
      }

      // Offline: return cache or fail
      if (cachedPost != null) {
        return cachedPost;
      }
      throw const NetworkFailure('No internet connection and no cached data');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to fetch post $postId', e, stackTrace);
      rethrow;
    }
  }

  /// Toggle like with optimistic update
  Future<PostModel> toggleLike({
    required String postId,
    required bool liked,
    String? requestId,
  }) async {
    AppLogger.logUserAction('toggleLike', {'postId': postId, 'liked': liked});

    try {
      // Get current post
      final currentPost = _cacheService.getCachedPost(postId);
      if (currentPost == null) {
        throw Exception('Post not found in cache');
      }

      // Apply optimistic update to cache
      final optimisticPost = currentPost.copyWith(
        isLikedByCurrentUser: liked,
        likeCount:
            liked ? currentPost.likeCount + 1 : currentPost.likeCount - 1,
        hasOptimisticError: false,
      );
      await _cacheService.updatePost(optimisticPost);

      // Check online status
      if (!await isOnline) {
        throw const NetworkFailure('No internet connection');
      }

      // Perform actual API call
      final updatedPost = await _apiService.toggleLike(
        postId,
        liked,
        requestId: requestId,
      );

      // Update cache with server response
      await _cacheService.updatePost(updatedPost);
      return updatedPost;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle like', e, stackTrace);

      // Mark the post with error state for UI feedback
      final currentPost = _cacheService.getCachedPost(postId);
      if (currentPost != null) {
        final errorPost = currentPost.copyWith(hasOptimisticError: true);
        await _cacheService.updatePost(errorPost);
      }

      rethrow;
    }
  }

  /// Revert optimistic update
  Future<void> revertOptimisticUpdate(PostModel originalPost) async {
    await _cacheService
        .updatePost(originalPost.copyWith(hasOptimisticError: false));
  }

  /// Toggle repost with optimistic update
  Future<PostModel> toggleRepost({
    required String postId,
    required bool reposted,
    String? requestId,
  }) async {
    AppLogger.logUserAction(
        'toggleRepost', {'postId': postId, 'reposted': reposted});

    try {
      // Get current post
      final currentPost = _cacheService.getCachedPost(postId);
      if (currentPost == null) {
        throw Exception('Post not found in cache');
      }

      // Apply optimistic update to cache
      final optimisticPost = currentPost.copyWith(
        isRepostedByCurrentUser: reposted,
        repostCount: reposted
            ? currentPost.repostCount + 1
            : currentPost.repostCount - 1,
        hasOptimisticError: false,
      );
      await _cacheService.updatePost(optimisticPost);

      // Check online status
      if (!await isOnline) {
        throw const NetworkFailure('No internet connection');
      }

      // Perform actual API call
      final updatedPost = await _apiService.toggleRepost(
        postId,
        reposted,
        requestId: requestId,
      );

      // Update cache with server response
      await _cacheService.updatePost(updatedPost);
      return updatedPost;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle repost', e, stackTrace);

      // Mark the post with error state for UI feedback
      final currentPost = _cacheService.getCachedPost(postId);
      if (currentPost != null) {
        final errorPost = currentPost.copyWith(hasOptimisticError: true);
        await _cacheService.updatePost(errorPost);
      }

      rethrow;
    }
  }

  /// Fetch replies for a post
  Future<List<ReplyModel>> fetchReplies({
    required String postId,
    String? requestId,
  }) async {
    try {
      // Try cache first
      final cachedReplies = _cacheService.getCachedReplies(postId);

      // If online, fetch fresh data
      if (await isOnline) {
        try {
          final replies =
              await _apiService.fetchReplies(postId, requestId: requestId);
          await _cacheService.cacheReplies(postId, replies);
          return replies;
        } catch (e) {
          // Return cache on network error
          if (cachedReplies != null) {
            AppLogger.warning('Network error, returning cached replies');
            return cachedReplies;
          }
          rethrow;
        }
      }

      // Offline: return cache or empty list
      return cachedReplies ?? [];
    } catch (e, stackTrace) {
      AppLogger.error(
          'Failed to fetch replies for post $postId', e, stackTrace);
      rethrow;
    }
  }

  /// Add a reply with optimistic update
  Future<ReplyModel> addReply({
    required String postId,
    required String content,
    String? requestId,
  }) async {
    AppLogger.logUserAction('addReply', {'postId': postId, 'content': content});

    try {
      // Check online status
      if (!await isOnline) {
        throw const NetworkFailure('No internet connection');
      }

      // Perform API call
      final reply = await _apiService.addReply(
        postId,
        content,
        requestId: requestId,
      );

      // Update cached replies
      final cachedReplies = _cacheService.getCachedReplies(postId) ?? [];
      await _cacheService.cacheReplies(postId, [...cachedReplies, reply]);

      // Update post's reply count in cache
      final cachedPost = _cacheService.getCachedPost(postId);
      if (cachedPost != null) {
        await _cacheService.updatePost(
          cachedPost.copyWith(replyCount: cachedPost.replyCount + 1),
        );
      }

      return reply;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to add reply', e, stackTrace);
      rethrow;
    }
  }

  /// Cancel a pending request
  void cancelRequest(String requestId) {
    _apiService.cancelRequest(requestId);
  }

  /// Check if cache has data
  bool hasCachedData() {
    return _cacheService.hasCachedData();
  }
}
