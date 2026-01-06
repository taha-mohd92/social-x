import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/post_model.dart';
import '../../../data/models/reply_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/post_repository.dart';
import '../../../core/utils/logger.dart';
import '../../../core/constants/app_constants.dart';

part 'post_detail_event.dart';
part 'post_detail_state.dart';

// Bloc for post detail screen
// manages post details and replies
class PostDetailBloc extends Bloc<PostDetailEvent, PostDetailState> {
  final PostRepository _repository;
  final _uuid = const Uuid();

  // keep track of active requests
  final Map<String, String> _activeRequests = {};

  PostDetailBloc({required PostRepository repository})
      : _repository = repository,
        super(const PostDetailState()) {
    on<PostDetailLoaded>(_onPostDetailLoaded);
    on<RepliesLoaded>(_onRepliesLoaded);
    on<ReplyAdded>(_onReplyAdded);
    on<PostDetailRefreshed>(_onPostDetailRefreshed);
    on<PostDetailLikeToggled>(_onPostDetailLikeToggled);
    on<PostDetailRepostToggled>(_onPostDetailRepostToggled);
  }

  Future<void> _onPostDetailLoaded(
    PostDetailLoaded event,
    Emitter<PostDetailState> emit,
  ) async {
    AppLogger.info('Loading post detail: ${event.postId}');
    emit(state.copyWith(postStatus: PostDetailStatus.loading));

    try {
      final requestId = _uuid.v4();
      _activeRequests['post_${event.postId}'] = requestId;

      final post = await _repository.fetchPost(
        event.postId,
        requestId: requestId,
      );

      _activeRequests.remove('post_${event.postId}');

      emit(state.copyWith(
        postStatus: PostDetailStatus.success,
        post: post,
        isOffline: !await _repository.isOnline,
      ));

      // load replies after post is loaded
      add(RepliesLoaded(postId: event.postId));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to load post detail', e, stackTrace);
      _activeRequests.remove('post_${event.postId}');

      emit(state.copyWith(
        postStatus: PostDetailStatus.failure,
        errorMessage: 'Failed to load post',
        isOffline: !await _repository.isOnline,
      ));
    }
  }

  Future<void> _onRepliesLoaded(
    RepliesLoaded event,
    Emitter<PostDetailState> emit,
  ) async {
    AppLogger.info('Loading replies for post: ${event.postId}');
    emit(state.copyWith(repliesStatus: RepliesStatus.loading));

    try {
      final requestId = _uuid.v4();
      _activeRequests['replies_${event.postId}'] = requestId;

      final replies = await _repository.fetchReplies(
        postId: event.postId,
        requestId: requestId,
      );

      _activeRequests.remove('replies_${event.postId}');

      emit(state.copyWith(
        repliesStatus: RepliesStatus.success,
        replies: replies,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to load replies', e, stackTrace);
      _activeRequests.remove('replies_${event.postId}');

      emit(state.copyWith(
        repliesStatus: RepliesStatus.failure,
        errorMessage: 'Failed to load replies',
      ));
    }
  }

  Future<void> _onReplyAdded(
    ReplyAdded event,
    Emitter<PostDetailState> emit,
  ) async {
    AppLogger.logUserAction('addReply', {
      'postId': event.postId,
      'contentLength': event.content.length,
    });

    // create temp reply to show immediately
    final optimisticReply = ReplyModel(
      id: 'temp_${_uuid.v4()}',
      postId: event.postId,
      author: const UserModel(
        id: AppConstants.currentUserId,
        username: AppConstants.currentUsername,
        displayName: AppConstants.currentDisplayName,
      ),
      content: event.content,
      createdAt: DateTime.now(),
      isPending: true,
    );

    // Add optimistically to UI
    final optimisticReplies = [...state.replies, optimisticReply];
    emit(state.copyWith(
      repliesStatus: RepliesStatus.adding,
      replies: optimisticReplies,
      post: state.post?.copyWith(
        replyCount: state.post!.replyCount + 1,
      ),
    ));

    try {
      final requestId = _uuid.v4();
      _activeRequests['add_reply_${event.postId}'] = requestId;

      final createdReply = await _repository.addReply(
        postId: event.postId,
        content: event.content,
        requestId: requestId,
      );

      _activeRequests.remove('add_reply_${event.postId}');

      // Replace optimistic reply with real one
      final updatedReplies = state.replies.map((reply) {
        return reply.id == optimisticReply.id ? createdReply : reply;
      }).toList();

      emit(state.copyWith(
        repliesStatus: RepliesStatus.success,
        replies: updatedReplies,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to add reply', e, stackTrace);
      _activeRequests.remove('add_reply_${event.postId}');

      // Remove optimistic reply on failure
      final revertedReplies = state.replies
          .where((reply) => reply.id != optimisticReply.id)
          .toList();

      emit(state.copyWith(
        repliesStatus: RepliesStatus.failure,
        replies: revertedReplies,
        errorMessage: 'Failed to add reply. Please try again.',
        post: state.post?.copyWith(
          replyCount: state.post!.replyCount - 1,
        ),
      ));
    }
  }

  Future<void> _onPostDetailRefreshed(
    PostDetailRefreshed event,
    Emitter<PostDetailState> emit,
  ) async {
    AppLogger.logUserAction('refreshPostDetail', {'postId': event.postId});

    try {
      final requestId = _uuid.v4();
      _activeRequests['refresh_${event.postId}'] = requestId;

      final post = await _repository.fetchPost(
        event.postId,
        requestId: requestId,
      );

      final repliesRequestId = _uuid.v4();
      _activeRequests['refresh_replies_${event.postId}'] = repliesRequestId;

      final replies = await _repository.fetchReplies(
        postId: event.postId,
        requestId: repliesRequestId,
      );

      _activeRequests.remove('refresh_${event.postId}');
      _activeRequests.remove('refresh_replies_${event.postId}');

      emit(state.copyWith(
        postStatus: PostDetailStatus.success,
        repliesStatus: RepliesStatus.success,
        post: post,
        replies: replies,
        isOffline: false,
      ));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to refresh post detail', e, stackTrace);
      _activeRequests.remove('refresh_${event.postId}');
      _activeRequests.remove('refresh_replies_${event.postId}');

      emit(state.copyWith(
        errorMessage: 'Failed to refresh',
        isOffline: !await _repository.isOnline,
      ));
    }
  }

  Future<void> _onPostDetailLikeToggled(
    PostDetailLikeToggled event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state.post == null) return;

    AppLogger.logUserAction('toggleLike', {
      'postId': event.postId,
      'liked': event.liked,
    });

    // Store original post for rollback
    final originalPost = state.post!;

    // Apply optimistic update
    final updatedPost = originalPost.copyWith(
      isLikedByCurrentUser: event.liked,
      likeCount:
          event.liked ? originalPost.likeCount + 1 : originalPost.likeCount - 1,
    );

    emit(state.copyWith(post: updatedPost));

    try {
      // Confirm with server
      final confirmedPost = await _repository.toggleLike(
        postId: event.postId,
        liked: event.liked,
      );

      emit(state.copyWith(post: confirmedPost));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle like', e, stackTrace);

      // Revert to original state
      emit(state.copyWith(
        post: originalPost.copyWith(hasOptimisticError: true),
      ));

      // Clear error after delay
      await Future.delayed(const Duration(seconds: 2));
      emit(state.copyWith(post: originalPost));
    }
  }

  Future<void> _onPostDetailRepostToggled(
    PostDetailRepostToggled event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state.post == null) return;

    AppLogger.logUserAction('toggleRepost', {
      'postId': event.postId,
      'reposted': event.reposted,
    });

    // Store original post for rollback
    final originalPost = state.post!;

    // Apply optimistic update
    final updatedPost = originalPost.copyWith(
      isRepostedByCurrentUser: event.reposted,
      repostCount: event.reposted
          ? originalPost.repostCount + 1
          : originalPost.repostCount - 1,
    );

    emit(state.copyWith(post: updatedPost));

    try {
      // Confirm with server
      final confirmedPost = await _repository.toggleRepost(
        postId: event.postId,
        reposted: event.reposted,
      );

      emit(state.copyWith(post: confirmedPost));
    } catch (e, stackTrace) {
      AppLogger.error('Failed to toggle repost', e, stackTrace);

      // Revert to original state
      emit(state.copyWith(
        post: originalPost.copyWith(hasOptimisticError: true),
      ));

      // Clear error after delay
      await Future.delayed(const Duration(seconds: 2));
      emit(state.copyWith(post: originalPost));
    }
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
