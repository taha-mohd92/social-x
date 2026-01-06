import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/post_model.dart';

// Widget for displaying a single post card
// tried to use const constructors where I could for better performance
class PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onRepost;
  final VoidCallback? onReply;
  final bool showFullContent;

  const PostCard({
    super.key,
    required this.post,
    required this.onTap,
    required this.onLike,
    required this.onRepost,
    this.onReply,
    this.showFullContent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: post.hasOptimisticError ? 4 : 1,
      color: post.hasOptimisticError
          ? Colors.red.shade50
          : Theme.of(context).cardColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 12),
              _buildContent(context),
              if (post.imageUrl != null) ...[
                const SizedBox(height: 12),
                _buildImage(),
              ],
              const SizedBox(height: 12),
              _buildInteractions(context),
              if (post.hasOptimisticError) ...[
                const SizedBox(height: 8),
                _buildErrorIndicator(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            post.author.displayName[0].toUpperCase(),
            style: const TextStyle(color: Colors.white),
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
                    post.author.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (post.author.isVerified) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.verified,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ],
              ),
              Text(
                '@${post.author.username}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        Text(
          _formatTimestamp(post.createdAt),
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    return Text(
      post.content,
      style: const TextStyle(fontSize: 15),
      maxLines: showFullContent ? null : 5,
      overflow: showFullContent ? null : TextOverflow.ellipsis,
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: post.imageUrl!,
        fit: BoxFit.cover,
        height: 200,
        width: double.infinity,
        placeholder: (context, url) => Container(
          height: 200,
          color: Colors.grey[300],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          height: 200,
          color: Colors.grey[300],
          child: const Icon(Icons.error), // show error icon if image fails
        ),
      ),
    );
  }

  Widget _buildInteractions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _InteractionButton(
          icon: Icons.chat_bubble_outline,
          count: post.replyCount,
          onPressed: onReply ?? onTap,
          color: Colors.grey[700]!,
        ),
        _InteractionButton(
          icon: post.isRepostedByCurrentUser ? Icons.repeat : Icons.repeat,
          count: post.repostCount,
          onPressed: onRepost,
          color:
              post.isRepostedByCurrentUser ? Colors.green : Colors.grey[700]!,
          isActive: post.isRepostedByCurrentUser,
        ),
        _InteractionButton(
          icon: post.isLikedByCurrentUser
              ? Icons.favorite
              : Icons.favorite_border,
          count: post.likeCount,
          onPressed: onLike,
          color: post.isLikedByCurrentUser ? Colors.red : Colors.grey[700]!,
          isActive: post.isLikedByCurrentUser,
        ),
      ],
    );
  }

  Widget _buildErrorIndicator(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: Colors.red.shade900),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Action failed. Tap to retry.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red.shade900,
              ),
            ),
          ),
        ],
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
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d';
    } else {
      return DateFormat('MMM d').format(timestamp);
    }
  }
}

class _InteractionButton extends StatelessWidget {
  final IconData icon;
  final int count;
  final VoidCallback onPressed;
  final Color color;
  final bool isActive;

  const _InteractionButton({
    required this.icon,
    required this.count,
    required this.onPressed,
    required this.color,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 6),
            Text(
              _formatCount(count),
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
