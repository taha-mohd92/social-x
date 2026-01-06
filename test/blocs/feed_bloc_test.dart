import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_x/data/models/post_model.dart';
import 'package:social_x/data/models/user_model.dart';
import 'package:social_x/data/repositories/post_repository.dart';
import 'package:social_x/presentation/blocs/feed/feed_bloc.dart';

class MockPostRepository extends Mock implements PostRepository {}

void main() {
  group('FeedBloc', () {
    late PostRepository repository;
    late FeedBloc feedBloc;

    final mockUser = const UserModel(
      id: 'user_1',
      username: 'testuser',
      displayName: 'Test User',
    );

    final mockPosts = List.generate(
      20,
      (i) => PostModel(
        id: 'post_$i',
        author: mockUser,
        content: 'Test post $i',
        createdAt: DateTime.now(),
        likeCount: i * 10,
        repostCount: i * 5,
        replyCount: i * 2,
      ),
    );

    setUp(() {
      repository = MockPostRepository();
      feedBloc = FeedBloc(repository: repository);
    });

    tearDown(() {
      feedBloc.close();
    });

    test('initial state is correct', () {
      expect(feedBloc.state, equals(const FeedState()));
      expect(feedBloc.state.status, equals(FeedStatus.initial));
      expect(feedBloc.state.posts, equals([]));
    });

    group('FeedStarted', () {
      blocTest<FeedBloc, FeedState>(
        'emits [loading, success] when posts are fetched successfully',
        setUp: () {
          when(() => repository.fetchPosts(
                page: 0,
                requestId: any(named: 'requestId'),
              )).thenAnswer((_) async => mockPosts);
          when(() => repository.isOnline).thenAnswer((_) async => true);
        },
        build: () => FeedBloc(repository: repository),
        act: (bloc) => bloc.add(FeedStarted()),
        expect: () => [
          const FeedState(status: FeedStatus.loading),
          FeedState(
            status: FeedStatus.success,
            posts: mockPosts,
            currentPage: 0,
            hasReachedMax: false,
            isOffline: false,
          ),
        ],
        verify: (_) {
          verify(() => repository.fetchPosts(
                page: 0,
                requestId: any(named: 'requestId'),
              )).called(1);
        },
      );

      blocTest<FeedBloc, FeedState>(
        'emits [loading, failure] when posts fetch fails',
        setUp: () {
          when(() => repository.fetchPosts(
                page: 0,
                requestId: any(named: 'requestId'),
              )).thenThrow(Exception('Network error'));
          when(() => repository.isOnline).thenAnswer((_) async => false);
        },
        build: () => FeedBloc(repository: repository),
        act: (bloc) => bloc.add(FeedStarted()),
        expect: () => [
          const FeedState(status: FeedStatus.loading),
          const FeedState(
            status: FeedStatus.failure,
            errorMessage: 'Failed to load feed. Please try again.',
            isOffline: true,
          ),
        ],
      );
    });

    group('FeedRefreshed', () {
      blocTest<FeedBloc, FeedState>(
        'refreshes feed and updates posts',
        setUp: () {
          when(() => repository.fetchPosts(
                page: 0,
                forceRefresh: true,
                requestId: any(named: 'requestId'),
              )).thenAnswer((_) async => mockPosts);
        },
        build: () => FeedBloc(repository: repository),
        seed: () => FeedState(
          status: FeedStatus.success,
          posts: mockPosts.take(10).toList(),
        ),
        act: (bloc) => bloc.add(FeedRefreshed()),
        expect: () => [
          FeedState(
            status: FeedStatus.success,
            posts: mockPosts,
            currentPage: 0,
            hasReachedMax: false,
            isOffline: false,
          ),
        ],
      );
    });

    group('PostLikeToggled', () {
      blocTest<FeedBloc, FeedState>(
        'toggles like optimistically and confirms with server',
        setUp: () {
          final updatedPost = mockPosts[0].copyWith(
            isLikedByCurrentUser: true,
            likeCount: mockPosts[0].likeCount + 1,
          );
          when(() => repository.toggleLike(
                postId: mockPosts[0].id,
                liked: true,
                requestId: any(named: 'requestId'),
              )).thenAnswer((_) async => updatedPost);
        },
        build: () => FeedBloc(repository: repository),
        seed: () => FeedState(
          status: FeedStatus.success,
          posts: [mockPosts[0]],
        ),
        act: (bloc) => bloc.add(
          PostLikeToggled(postId: mockPosts[0].id, liked: true),
        ),
        expect: () => [
          FeedState(
            status: FeedStatus.success,
            posts: [
              mockPosts[0].copyWith(
                isLikedByCurrentUser: true,
                likeCount: mockPosts[0].likeCount + 1,
              ),
            ],
            optimisticUpdates: {mockPosts[0].id: mockPosts[0]},
          ),
          FeedState(
            status: FeedStatus.success,
            posts: [
              mockPosts[0].copyWith(
                isLikedByCurrentUser: true,
                likeCount: mockPosts[0].likeCount + 1,
              ),
            ],
            optimisticUpdates: {},
          ),
        ],
      );

      blocTest<FeedBloc, FeedState>(
        'reverts optimistic update on failure',
        setUp: () {
          when(() => repository.toggleLike(
                postId: mockPosts[0].id,
                liked: true,
                requestId: any(named: 'requestId'),
              )).thenThrow(Exception('Network error'));
        },
        build: () => FeedBloc(repository: repository),
        seed: () => FeedState(
          status: FeedStatus.success,
          posts: [mockPosts[0]],
        ),
        act: (bloc) => bloc.add(
          PostLikeToggled(postId: mockPosts[0].id, liked: true),
        ),
        expect: () => [
          FeedState(
            status: FeedStatus.success,
            posts: [
              mockPosts[0].copyWith(
                isLikedByCurrentUser: true,
                likeCount: mockPosts[0].likeCount + 1,
              ),
            ],
            optimisticUpdates: {mockPosts[0].id: mockPosts[0]},
          ),
          FeedState(
            status: FeedStatus.success,
            posts: [mockPosts[0].copyWith(hasOptimisticError: true)],
            errorMessage: 'Failed to update like. Please try again.',
            optimisticUpdates: {},
          ),
        ],
      );
    });

    group('FeedNextPageRequested', () {
      blocTest<FeedBloc, FeedState>(
        'loads next page of posts',
        setUp: () {
          when(() => repository.fetchPosts(
                page: 1,
                requestId: any(named: 'requestId'),
              )).thenAnswer((_) async => mockPosts.skip(20).take(20).toList());
        },
        build: () => FeedBloc(repository: repository),
        seed: () => FeedState(
          status: FeedStatus.success,
          posts: mockPosts.take(20).toList(),
          currentPage: 0,
        ),
        act: (bloc) => bloc.add(FeedNextPageRequested()),
        expect: () => [
          FeedState(
            status: FeedStatus.loadingMore,
            posts: mockPosts.take(20).toList(),
            currentPage: 0,
          ),
          FeedState(
            status: FeedStatus.success,
            posts: mockPosts.take(20).toList(),
            currentPage: 1,
            hasReachedMax: false,
          ),
        ],
      );
    });
  });
}
