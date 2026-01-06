import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/feed/feed_bloc.dart';
import '../../widgets/post_card.dart';
import '../detail/post_detail_screen.dart';

// Main feed screen
// has infinite scroll and pull to refresh
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Initial load
    context.read<FeedBloc>().add(FeedStarted());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<FeedBloc>().add(FeedNextPageRequested());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    // start loading more posts 500px before hitting bottom
    // makes scrolling feel smoother
    return currentScroll >= (maxScroll - 500);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Social X'),
        actions: [
          BlocBuilder<FeedBloc, FeedState>(
            builder: (context, state) {
              if (state.isOffline) {
                return const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Chip(
                    label: Text('Offline', style: TextStyle(fontSize: 12)),
                    avatar: Icon(Icons.cloud_off, size: 16),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocConsumer<FeedBloc, FeedState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                action: SnackBarAction(
                  label: 'Dismiss',
                  onPressed: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  },
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        builder: (context, state) {
          switch (state.status) {
            case FeedStatus.initial:
            case FeedStatus.loading:
              return const Center(child: CircularProgressIndicator());

            case FeedStatus.failure:
              if (state.posts.isEmpty) {
                return _buildErrorView(context);
              }
              // Show posts even if refresh failed
              return _buildPostsList(context, state);

            case FeedStatus.success:
            case FeedStatus.loadingMore:
              return _buildPostsList(context, state);
          }
        },
      ),
    );
  }

  Widget _buildErrorView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'Failed to load feed',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please check your connection and try again',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              context.read<FeedBloc>().add(FeedStarted());
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsList(BuildContext context, FeedState state) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<FeedBloc>().add(FeedRefreshed());
        // Wait for refresh to complete
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        // Performance optimization: set cache extent
        cacheExtent: 500,
        itemCount:
            state.hasReachedMax ? state.posts.length : state.posts.length + 1,
        itemBuilder: (context, index) {
          if (index >= state.posts.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final post = state.posts[index];

          return PostCard(
            key: ValueKey(post.id), // Important for list stability
            post: post,
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PostDetailScreen(postId: post.id),
                ),
              );
              // Refresh this specific post when returning from detail view
              if (context.mounted) {
                context.read<FeedBloc>().add(PostRefreshed(postId: post.id));
              }
            },
            onLike: () {
              context.read<FeedBloc>().add(
                    PostLikeToggled(
                      postId: post.id,
                      liked: !post.isLikedByCurrentUser,
                    ),
                  );
            },
            onRepost: () {
              context.read<FeedBloc>().add(
                    PostRepostToggled(
                      postId: post.id,
                      reposted: !post.isRepostedByCurrentUser,
                    ),
                  );
            },
            onReply: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PostDetailScreen(postId: post.id),
                ),
              );
              // Refresh this specific post when returning from detail view
              if (context.mounted) {
                context.read<FeedBloc>().add(PostRefreshed(postId: post.id));
              }
            },
          );
        },
      ),
    );
  }
}
