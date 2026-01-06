import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:social_x/data/datasources/cache_service.dart';
import 'package:social_x/data/datasources/mock_api_service.dart' as api;
import 'package:social_x/data/models/post_model.dart';
import 'package:social_x/data/models/user_model.dart';
import 'package:social_x/data/repositories/post_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class MockApiService extends Mock implements api.MockApiService {}

class MockCacheService extends Mock implements CacheService {}

class MockConnectivity extends Mock implements Connectivity {}

void main() {
  group('PostRepository', () {
    late MockApiService apiService;
    late CacheService cacheService;
    late Connectivity connectivity;
    late PostRepository repository;

    final mockUser = const UserModel(
      id: 'user_1',
      username: 'testuser',
      displayName: 'Test User',
    );

    final mockPost = PostModel(
      id: 'post_1',
      author: mockUser,
      content: 'Test post',
      createdAt: DateTime.now(),
      likeCount: 10,
      repostCount: 5,
      replyCount: 3,
    );

    setUp(() {
      apiService = MockApiService();
      cacheService = MockCacheService();
      connectivity = MockConnectivity();
      repository = PostRepository(
        apiService: apiService,
        cacheService: cacheService,
        connectivity: connectivity,
      );
    });

    group('fetchPosts', () {
      test(
          'returns cached posts when available and triggers background refresh',
          () async {
        // Arrange
        when(() => cacheService.getCachedPosts(0))
            .thenAnswer((_) async => [mockPost]);
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => ConnectivityResult.wifi);
        when(() => apiService.fetchPosts(
                page: 0, requestId: any(named: 'requestId')))
            .thenAnswer((_) async => [mockPost]);
        when(() => cacheService.cachePosts([mockPost], 0))
            .thenAnswer((_) async => {});

        // Act
        final result = await repository.fetchPosts(page: 0);

        // Assert
        expect(result, equals([mockPost]));
        verify(() => cacheService.getCachedPosts(0)).called(1);
      });

      test('fetches from network when cache is empty', () async {
        // Arrange
        when(() => cacheService.getCachedPosts(0)).thenAnswer((_) async => []);
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => ConnectivityResult.wifi);
        when(() => apiService.fetchPosts(
                page: 0, requestId: any(named: 'requestId')))
            .thenAnswer((_) async => [mockPost]);
        when(() => cacheService.cachePosts([mockPost], 0))
            .thenAnswer((_) async => {});

        // Act
        final result = await repository.fetchPosts(page: 0);

        // Assert
        expect(result, equals([mockPost]));
        verify(() => apiService.fetchPosts(
            page: 0, requestId: any(named: 'requestId'))).called(1);
        verify(() => cacheService.cachePosts([mockPost], 0)).called(1);
      });

      test('throws NetworkFailure when offline and no cache', () async {
        // Arrange
        when(() => cacheService.getCachedPosts(0)).thenAnswer((_) async => []);
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => ConnectivityResult.none);

        // Act & Assert
        expect(
          () => repository.fetchPosts(page: 0),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('toggleLike', () {
      test('performs optimistic update and confirms with server', () async {
        // Arrange
        when(() => cacheService.getCachedPost('post_1')).thenReturn(mockPost);
        when(() => cacheService.updatePost(any())).thenAnswer((_) async => {});
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => ConnectivityResult.wifi);
        when(() => apiService.toggleLike('post_1', true,
                requestId: any(named: 'requestId')))
            .thenAnswer((_) async => mockPost.copyWith(
                  isLikedByCurrentUser: true,
                  likeCount: 11,
                ));

        // Act
        final result = await repository.toggleLike(
          postId: 'post_1',
          liked: true,
        );

        // Assert
        expect(result.isLikedByCurrentUser, true);
        expect(result.likeCount, 11);
        verify(() => cacheService.updatePost(any()))
            .called(2); // Optimistic + Confirmed
      });

      test('marks post with error on failure', () async {
        // Arrange
        when(() => cacheService.getCachedPost('post_1')).thenReturn(mockPost);
        when(() => cacheService.updatePost(any())).thenAnswer((_) async => {});
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) async => ConnectivityResult.wifi);
        when(() => apiService.toggleLike('post_1', true,
                requestId: any(named: 'requestId')))
            .thenThrow(Exception('Network error'));

        // Act & Assert
        expect(
          () => repository.toggleLike(postId: 'post_1', liked: true),
          throwsException,
        );

        // Verify error state was set
        verify(() => cacheService.updatePost(
              any(
                  that: isA<PostModel>().having(
                      (p) => p.hasOptimisticError, 'hasOptimisticError', true)),
            )).called(1);
      });
    });
  });
}
