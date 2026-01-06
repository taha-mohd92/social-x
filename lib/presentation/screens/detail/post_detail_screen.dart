import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/post_detail/post_detail_bloc.dart';
import '../../blocs/feed/feed_bloc.dart';
import '../../widgets/post_card.dart';
import '../../../data/models/reply_model.dart';
import '../../../data/repositories/post_repository.dart';
import 'package:intl/intl.dart';

// Post detail page
// shows a single post with all its replies
class PostDetailScreen extends StatelessWidget {
  final String postId;

  const PostDetailScreen({
    super.key,
    required this.postId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PostDetailBloc(
        repository: context.read<PostRepository>(),
      )..add(PostDetailLoaded(postId: postId)),
      child: _PostDetailView(postId: postId),
    );
  }
}

class _PostDetailView extends StatelessWidget {
  final String postId;

  const _PostDetailView({required this.postId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<PostDetailBloc>().add(
                    PostDetailRefreshed(postId: postId),
                  );
            },
          ),
        ],
      ),
      body: BlocConsumer<PostDetailBloc, PostDetailState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.postStatus == PostDetailStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.postStatus == PostDetailStatus.failure &&
              state.post == null) {
            return _buildErrorView(context);
          }

          if (state.post == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // the main post
                      PostCard(
                        post: state.post!,
                        onTap: () {},
                        onLike: () {
                          context.read<PostDetailBloc>().add(
                                PostDetailLikeToggled(
                                  postId: state.post!.id,
                                  liked: !state.post!.isLikedByCurrentUser,
                                ),
                              );
                        },
                        onRepost: () {
                          context.read<PostDetailBloc>().add(
                                PostDetailRepostToggled(
                                  postId: state.post!.id,
                                  reposted:
                                      !state.post!.isRepostedByCurrentUser,
                                ),
                              );
                        },
                        showFullContent: true,
                      ),
                      const Divider(thickness: 8),

                      // Replies section
                      _buildRepliesSection(context, state),
                    ],
                  ),
                ),
              ),

              // Reply input
              _buildReplyInput(context, state),
            ],
          );
        },
      ),
    );
  }

  Widget _buildErrorView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'Failed to load post',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              context.read<PostDetailBloc>().add(
                    PostDetailLoaded(postId: postId),
                  );
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildRepliesSection(BuildContext context, PostDetailState state) {
    if (state.repliesStatus == RepliesStatus.loading && state.replies.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.replies.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32.0),
        child: Center(
          child: Text(
            'No replies yet. Be the first to reply!',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.replies.length,
      separatorBuilder: (context, index) => const Divider(indent: 16),
      itemBuilder: (context, index) {
        final reply = state.replies[index];
        return _ReplyCard(reply: reply);
      },
    );
  }

  Widget _buildReplyInput(BuildContext context, PostDetailState state) {
    final controller = TextEditingController();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'Post your reply',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              onPressed: state.repliesStatus == RepliesStatus.adding
                  ? null
                  : () {
                      final content = controller.text.trim();
                      if (content.isNotEmpty) {
                        context.read<PostDetailBloc>().add(
                              ReplyAdded(
                                postId: postId,
                                content: content,
                              ),
                            );
                        controller.clear();
                        FocusScope.of(context).unfocus();
                      }
                    },
              icon: state.repliesStatus == RepliesStatus.adding
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              color: Theme.of(context).primaryColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplyCard extends StatelessWidget {
  final ReplyModel reply;

  const _ReplyCard({required this.reply});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: reply.isPending ? 0.6 : 1.0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    reply.author.displayName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            reply.author.displayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          if (reply.author.isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified,
                              size: 14,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                          if (reply.isPending) ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '@${reply.author.username}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatTimestamp(reply.createdAt),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              reply.content,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (reply.likeCount > 0) ...[
                  Icon(
                    Icons.favorite_border,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    reply.likeCount.toString(),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else {
      return DateFormat('MMM d').format(timestamp);
    }
  }
}
