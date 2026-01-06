class AppConstants {
  // API stuff
  static const String baseUrl = 'https://api.socialx.example.com';
  static const Duration apiTimeout = Duration(seconds: 10);

  // how many posts per page
  static const int postsPerPage = 20;
  static const int maxCachedPages = 10;

  // cache config
  static const String postsBoxName = 'posts_cache';
  static const String repliesBoxName = 'replies_cache';
  static const String usersBoxName = 'users_cache';
  static const Duration cacheExpiry = Duration(hours: 24);

  // Performance
  static const int listViewCacheExtent = 500;

  // add delays to simulate real network
  static const Duration minNetworkDelay = Duration(milliseconds: 300);
  static const Duration maxNetworkDelay = Duration(milliseconds: 1500);

  // simulate some failures to test error handling
  // TODO: set this to 0 in production!
  static const double networkFailureRate = 0.15; // 15% failure rate

  // mock current user
  static const String currentUserId = 'current_user_001';
  static const String currentUsername = 'you';
  static const String currentDisplayName = 'You';
}
