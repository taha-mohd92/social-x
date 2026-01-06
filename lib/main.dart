import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/datasources/cache_service.dart';
import 'data/datasources/mock_api_service.dart';
import 'data/repositories/post_repository.dart';
import 'data/models/user_model.dart';
import 'data/models/post_model.dart';
import 'data/models/reply_model.dart';
import 'presentation/blocs/feed/feed_bloc.dart';
import 'presentation/screens/feed/home_feed_screen.dart';
import 'core/utils/logger.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppLogger.info('🚀 App starting...');

  // init hive for local storage
  await Hive.initFlutter();

  // register the adapters - need to do this before opening boxes
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(UserModelAdapter());
  }
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(PostModelAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(ReplyModelAdapter());
  }

  AppLogger.info('✅ Hive initialized and adapters registered');

  // setup cache service
  final cacheService = CacheService();
  await cacheService.initialize();

  // init api and repo
  final apiService = MockApiService();
  final repository = PostRepository(
    apiService: apiService,
    cacheService: cacheService,
  );

  AppLogger.info('✅ Services initialized');

  runApp(SocialXApp(repository: repository));
}

class SocialXApp extends StatelessWidget {
  final PostRepository repository;

  const SocialXApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: repository,
      child: BlocProvider(
        create: (context) => FeedBloc(repository: repository),
        child: MaterialApp(
          title: 'Social X',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              centerTitle: false,
              elevation: 1,
            ),
          ),
          home: const HomeFeedScreen(),
        ),
      ),
    );
  }
}
