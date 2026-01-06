import 'package:logger/logger.dart';

// Logger utility for the app
// TODO: hook this up to Firebase Crashlytics when we go live
class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
    ),
  );

  // simple timer map for tracking performance
  static final Map<String, DateTime> _timers = {};

  static void debug(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  static void info(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  static void warning(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  /// Start a performance timer
  static void startTimer(String label) {
    _timers[label] = DateTime.now();
  }

  /// End a performance timer and log the duration
  static void endTimer(String label) {
    if (_timers.containsKey(label)) {
      final duration = DateTime.now().difference(_timers[label]!);
      info('⏱️ $label took ${duration.inMilliseconds}ms');
      _timers.remove(label);
    }
  }

  // track user actions - useful for debugging
  static void logUserAction(String action, [Map<String, dynamic>? metadata]) {
    info('👤 User Action: $action${metadata != null ? ' | $metadata' : ''}');
    // TODO: send to Firebase Analytics later
  }

  /// Log a network request
  static void logNetworkRequest(String method, String endpoint,
      {int? statusCode}) {
    final status = statusCode != null ? ' [$statusCode]' : '';
    debug('🌐 $method $endpoint$status');
  }

  /// Log cache operations
  static void logCacheOperation(String operation, String key,
      {bool hit = false}) {
    final hitMsg = hit ? ' ✓' : '';
    debug('💾 Cache $operation: $key$hitMsg');
  }
}
