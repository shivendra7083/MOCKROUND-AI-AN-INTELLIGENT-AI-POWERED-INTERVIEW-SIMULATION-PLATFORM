import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API Configuration
/// 
/// Configure your backend URL in .env:
/// ```
/// API_BASE_URL=http://localhost:3000/api
/// API_TIMEOUT=60
/// ```
class ApiConstants {
  ApiConstants._();

  /// Default base URL (local development)
  static const String _defaultBaseUrl = 'http://localhost:3000/api';

  /// Base URL for the API (reads from .env, falls back to localhost)
  static String get baseUrl {
    final url = dotenv.env['API_BASE_URL'];
    if (url != null && url.isNotEmpty) {
      return url;
    }
    return _defaultBaseUrl;
  }

  /// Start interview endpoint
  static const String startInterview = '/ai-interview/start';

  /// Start interview with uploads endpoint
  static const String startInterviewWithUploads = '/ai-interview/start-with-uploads';

  /// Evaluate interview endpoint
  static const String evaluateInterview = '/ai-interview/evaluate';

  /// Pro Interview Start
  static const String proStartSession = '/pro/start-session';

  /// Coach Module
  static const String startCoachSession = '/coach/start-session';
  static const String evaluateCoachSession = '/coach/evaluate-session';
  static const String getHomework = '/coach/homework';
  static const String completeHomework = '/coach/homework/complete';
  static const String getCoachScores = '/coach/scores';

  /// API timeout duration (from .env or default 60 seconds)
  static Duration get timeout => Duration(
      seconds: int.tryParse(dotenv.env['API_TIMEOUT'] ?? '60') ?? 60);
}
