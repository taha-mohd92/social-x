import 'package:hive/hive.dart';
import '../models/post_model.dart';
import '../models/reply_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/logger.dart';

// Cache service using Hive
// stores posts and replies locally for offline support
class CacheService {
  // hive boxes for storing data
  Box<PostModel>? _postsBox;
  Box<List>? _repliesBox; // storing reply lists

  // metadata to track when things were cached
  Box<Map>? _metadataBox;

  Future<void> initialize() async {
    try {
      // adapters already registered in main.dart

      // open the boxes
      _postsBox = await Hive.openBox<PostModel>(AppConstants.postsBoxName);
      _repliesBox = await Hive.openBox<List>(AppConstants.repliesBoxName);
      _metadataBox = await Hive.openBox<Map>('cache_metadata');

      // clear old cache
      await _postsBox?.clear();
      await _repliesBox?.clear();
      await _metadataBox?.clear();
      AppLogger.info('Old cache cleared to fix data consistency');

      AppLogger.info('Cache initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize cache', e, stackTrace);
      rethrow;
    }
  }

  /// Cache posts with pagination support
  Future<void> cachePosts(List<PostModel> posts, int page) async {
    try {
      AppLogger.startTimer('cachePosts');

      for (final post in posts) {
        await _postsBox?.put(post.id, post);
      }

      // save page metadata so we know what's cached
      await _metadataBox?.put('posts_page_$page', {
        'ids': posts.map((p) => p.id).toList(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      AppLogger.logCacheOperation('WRITE', 'posts_page_$page');
      AppLogger.endTimer('cachePosts');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to cache posts', e, stackTrace);
    }
  }

  /// Get cached posts for a specific page
  Future<List<PostModel>> getCachedPosts(int page) async {
    try {
      AppLogger.startTimer('getCachedPosts');

      final metadata = _metadataBox?.get('posts_page_$page');
      if (metadata == null) {
        AppLogger.logCacheOperation('READ', 'posts_page_$page', hit: false);
        return [];
      }

      // check if the cache is too old
      final timestamp = metadata['timestamp'] as int;
      final cacheAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      if (cacheAge > AppConstants.cacheExpiry.inMilliseconds) {
        AppLogger.info('Cache expired for page $page');
        return [];
      }

      final ids = (metadata['ids'] as List).cast<String>();
      final posts = <PostModel>[];

      for (final id in ids) {
        final post = _postsBox?.get(id);
        if (post != null) {
          posts.add(post);
        }
      }

      AppLogger.logCacheOperation('READ', 'posts_page_$page',
          hit: posts.isNotEmpty);
      AppLogger.endTimer('getCachedPosts');
      return posts;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get cached posts', e, stackTrace);
      return [];
    }
  }

  // update post in cache (used for likes/reposts)
  Future<void> updatePost(PostModel post) async {
    try {
      await _postsBox?.put(post.id, post);
      AppLogger.logCacheOperation('UPDATE', post.id);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to update cached post', e, stackTrace);
    }
  }

  /// Get a single post from cache
  PostModel? getCachedPost(String postId) {
    try {
      final post = _postsBox?.get(postId);
      AppLogger.logCacheOperation('READ', postId, hit: post != null);
      return post;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get cached post', e, stackTrace);
      return null;
    }
  }

  /// Cache replies for a post
  Future<void> cacheReplies(String postId, List<ReplyModel> replies) async {
    try {
      await _repliesBox?.put(postId, replies);
      await _metadataBox?.put('replies_$postId', {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      AppLogger.logCacheOperation('WRITE', 'replies_$postId');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to cache replies', e, stackTrace);
    }
  }

  /// Get cached replies for a post
  List<ReplyModel>? getCachedReplies(String postId) {
    try {
      final metadata = _metadataBox?.get('replies_$postId');
      if (metadata == null) {
        AppLogger.logCacheOperation('READ', 'replies_$postId', hit: false);
        return null;
      }

      // Check if cache is stale
      final timestamp = metadata['timestamp'] as int?;
      if (timestamp == null) return null;
      final cacheAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      if (cacheAge > AppConstants.cacheExpiry.inMilliseconds) {
        return null;
      }

      final replies = _repliesBox?.get(postId);
      final result = replies?.cast<ReplyModel>();
      AppLogger.logCacheOperation('READ', 'replies_$postId',
          hit: result != null);
      return result;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to get cached replies', e, stackTrace);
      return null;
    }
  }

  /// Check if we have any cached data (for cold start)
  bool hasCachedData() {
    return (_postsBox?.isNotEmpty ?? false);
  }

  /// Clear all cache
  Future<void> clearCache() async {
    try {
      await _postsBox?.clear();
      await _repliesBox?.clear();
      await _metadataBox?.clear();
      AppLogger.info('Cache cleared');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear cache', e, stackTrace);
    }
  }

  /// Get cache size for metrics
  int getCacheSize() {
    return (_postsBox?.length ?? 0) + (_repliesBox?.length ?? 0);
  }
}
