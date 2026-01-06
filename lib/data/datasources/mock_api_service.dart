import 'dart:math';
import 'dart:async';
import 'package:uuid/uuid.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../models/reply_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/logger.dart';

// Mock API service for testing
// simulates network delays and occasional failures to test error handling
class MockApiService {
  final _uuid = const Uuid();
  final _random = Random();

  // fake database in memory
  final List<PostModel> _posts = [];
  final Map<String, List<ReplyModel>> _replies = {};

  // keep track of pending requests
  final Map<String, Completer> _pendingRequests = {};

  MockApiService() {
    _initializeMockData();
  }

  // fake delay to simulate network
  Future<void> _simulateNetworkDelay() async {
    final delayMs = AppConstants.minNetworkDelay.inMilliseconds +
        _random.nextInt(
          AppConstants.maxNetworkDelay.inMilliseconds -
              AppConstants.minNetworkDelay.inMilliseconds,
        );
    await Future.delayed(Duration(milliseconds: delayMs));
  }

  // randomly fail requests to test error handling
  void _simulateNetworkFailure(String operation) {
    if (_random.nextDouble() < AppConstants.networkFailureRate) {
      AppLogger.warning('Simulated network failure for: $operation');
      throw Exception('Network request failed');
    }
  }

  // get paginated posts
  Future<List<PostModel>> fetchPosts({
    required int page,
    int limit = AppConstants.postsPerPage,
    String? requestId,
  }) async {
    AppLogger.logNetworkRequest('GET', '/posts?page=$page&limit=$limit');

    final completer = Completer<List<PostModel>>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('fetchPosts');

      final startIndex = page * limit;
      final endIndex = min(startIndex + limit, _posts.length);

      if (startIndex >= _posts.length) {
        completer.complete([]);
        return [];
      }

      final result = _posts.sublist(startIndex, endIndex);
      AppLogger.logNetworkRequest('GET', '/posts', statusCode: 200);
      completer.complete(result);
      return result;
    } catch (e) {
      AppLogger.logNetworkRequest('GET', '/posts', statusCode: 500);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // get a single post by id
  Future<PostModel> fetchPost(String postId, {String? requestId}) async {
    AppLogger.logNetworkRequest('GET', '/posts/$postId');

    final completer = Completer<PostModel>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('fetchPost');

      final post = _posts.firstWhere((p) => p.id == postId);
      AppLogger.logNetworkRequest('GET', '/posts/$postId', statusCode: 200);
      completer.complete(post);
      return post;
    } catch (e) {
      AppLogger.logNetworkRequest('GET', '/posts/$postId', statusCode: 404);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // handle like/unlike
  Future<PostModel> toggleLike(String postId, bool liked,
      {String? requestId}) async {
    AppLogger.logNetworkRequest('POST', '/posts/$postId/like');

    final completer = Completer<PostModel>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('toggleLike');

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index == -1) throw Exception('Post not found');

      final post = _posts[index];
      final updatedPost = post.copyWith(
        isLikedByCurrentUser: liked,
        likeCount: liked ? post.likeCount + 1 : post.likeCount - 1,
        lastUpdated: DateTime.now(),
      );
      _posts[index] = updatedPost;

      AppLogger.logNetworkRequest('POST', '/posts/$postId/like',
          statusCode: 200);
      completer.complete(updatedPost);
      return updatedPost;
    } catch (e) {
      AppLogger.logNetworkRequest('POST', '/posts/$postId/like',
          statusCode: 500);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // handle repost toggle
  Future<PostModel> toggleRepost(String postId, bool reposted,
      {String? requestId}) async {
    AppLogger.logNetworkRequest('POST', '/posts/$postId/repost');

    final completer = Completer<PostModel>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('toggleRepost');

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index == -1) throw Exception('Post not found');

      final post = _posts[index];
      final updatedPost = post.copyWith(
        isRepostedByCurrentUser: reposted,
        repostCount: reposted ? post.repostCount + 1 : post.repostCount - 1,
        lastUpdated: DateTime.now(),
      );
      _posts[index] = updatedPost;

      AppLogger.logNetworkRequest('POST', '/posts/$postId/repost',
          statusCode: 200);
      completer.complete(updatedPost);
      return updatedPost;
    } catch (e) {
      AppLogger.logNetworkRequest('POST', '/posts/$postId/repost',
          statusCode: 500);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // get replies for a post
  Future<List<ReplyModel>> fetchReplies(String postId,
      {String? requestId}) async {
    AppLogger.logNetworkRequest('GET', '/posts/$postId/replies');

    final completer = Completer<List<ReplyModel>>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('fetchReplies');

      final replies = _replies[postId] ?? [];
      AppLogger.logNetworkRequest('GET', '/posts/$postId/replies',
          statusCode: 200);
      completer.complete(replies);
      return replies;
    } catch (e) {
      AppLogger.logNetworkRequest('GET', '/posts/$postId/replies',
          statusCode: 500);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // add a new reply
  Future<ReplyModel> addReply(String postId, String content,
      {String? requestId}) async {
    AppLogger.logNetworkRequest('POST', '/posts/$postId/replies');

    final completer = Completer<ReplyModel>();
    if (requestId != null) {
      _pendingRequests[requestId] = completer;
    }

    try {
      await _simulateNetworkDelay();
      _simulateNetworkFailure('addReply');

      // create the new reply
      final reply = ReplyModel(
        id: _uuid.v4(),
        postId: postId,
        author: const UserModel(
          id: AppConstants.currentUserId,
          username: AppConstants.currentUsername,
          displayName: AppConstants.currentDisplayName,
        ),
        content: content,
        createdAt: DateTime.now(),
      );

      // Add to replies
      if (!_replies.containsKey(postId)) {
        _replies[postId] = [];
      }
      _replies[postId]!.add(reply);

      // Update post reply count
      final postIndex = _posts.indexWhere((p) => p.id == postId);
      if (postIndex != -1) {
        _posts[postIndex] = _posts[postIndex].copyWith(
          replyCount: _posts[postIndex].replyCount + 1,
          lastUpdated: DateTime.now(),
        );
      }

      AppLogger.logNetworkRequest('POST', '/posts/$postId/replies',
          statusCode: 201);
      completer.complete(reply);
      return reply;
    } catch (e) {
      AppLogger.logNetworkRequest('POST', '/posts/$postId/replies',
          statusCode: 500);
      completer.completeError(e);
      rethrow;
    } finally {
      if (requestId != null) {
        _pendingRequests.remove(requestId);
      }
    }
  }

  // cancel an ongoing request
  void cancelRequest(String requestId) {
    if (_pendingRequests.containsKey(requestId)) {
      _pendingRequests[requestId]!.completeError('Request cancelled');
      _pendingRequests.remove(requestId);
      AppLogger.info('Cancelled request: $requestId');
    }
  }

  void _initializeMockData() {
    final users = _generateMockUsers();

    // generate 100 posts for testing
    for (int i = 0; i < 100; i++) {
      final author = users[i % users.length];

      // generate replies first if needed
      List<ReplyModel>? postReplies;
      if (i % 3 == 0) {
        postReplies =
            _generateMockReplies('post_${i.toString().padLeft(3, '0')}', users);
      }

      final post = PostModel(
        id: 'post_${i.toString().padLeft(3, '0')}',
        author: author,
        content: _generateMockContent(i),
        createdAt: DateTime.now().subtract(Duration(hours: i)),
        likeCount: _random.nextInt(1000),
        repostCount: _random.nextInt(200),
        replyCount: postReplies?.length ?? 0, // actual reply count
        isLikedByCurrentUser: _random.nextBool(),
        isRepostedByCurrentUser: _random.nextBool(),
        imageUrl: i % 5 == 0 ? 'https://picsum.photos/seed/$i/400/300' : null,
        lastUpdated: DateTime.now(),
      );
      _posts.add(post);

      // store replies
      if (postReplies != null) {
        _replies[post.id] = postReplies;
      }
    }

    AppLogger.info('Initialized ${_posts.length} mock posts');
  }

  List<UserModel> _generateMockUsers() {
    return [
      const UserModel(
        id: 'user_001',
        username: 'techguru',
        displayName: 'Tech Guru',
        isVerified: true,
      ),
      const UserModel(
        id: 'user_002',
        username: 'designlover',
        displayName: 'Design Enthusiast',
        isVerified: false,
      ),
      const UserModel(
        id: 'user_003',
        username: 'flutterdev',
        displayName: 'Flutter Dev',
        isVerified: true,
      ),
      const UserModel(
        id: 'user_004',
        username: 'mobilefirst',
        displayName: 'Mobile First',
        isVerified: false,
      ),
      const UserModel(
        id: 'user_005',
        username: 'codewizard',
        displayName: 'Code Wizard',
        isVerified: true,
      ),
    ];
  }

  String _generateMockContent(int index) {
    final contents = [
      'Just shipped a new feature with Flutter! The performance improvements are incredible. 🚀',
      'Working on optimizing our mobile app\'s offline capabilities. Caching strategies are fascinating!',
      'Hot take: State management is more about architecture than the library you choose.',
      'Anyone else excited about the latest Flutter updates? The rendering improvements are game-changing.',
      'Deep diving into Bloc patterns today. The separation of concerns is really elegant.',
      'Mobile-first development isn\'t just about responsive design, it\'s about understanding platform constraints.',
      'Just implemented optimistic updates in our feed. The UX improvement is noticeable immediately.',
      'Performance profiling shows our feed can handle 10k+ items without frame drops. Proud of the team!',
      'Offline-first architecture saved us during that network outage. Users didn\'t even notice.',
      'Testing strategy matters. Caught 3 critical bugs in bloc logic before production.',
    ];
    // cycle through the content options
    return contents[index % contents.length];
  }

  List<ReplyModel> _generateMockReplies(String postId, List<UserModel> users) {
    final count = _random.nextInt(5) + 1; // random number of replies
    return List.generate(count, (i) {
      return ReplyModel(
        id: _uuid.v4(),
        postId: postId,
        author: users[_random.nextInt(users.length)],
        content:
            'Great point! I totally agree with this perspective.',
        createdAt: DateTime.now().subtract(Duration(minutes: i * 15)),
        likeCount: _random.nextInt(50),
      );
    });
  }
}
