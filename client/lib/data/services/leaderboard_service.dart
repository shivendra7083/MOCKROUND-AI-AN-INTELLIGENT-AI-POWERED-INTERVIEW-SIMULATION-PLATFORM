import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class LeaderboardEntry {
  final String userId;
  final String username;
  final int xp;
  final int rank;

  LeaderboardEntry({
    required this.userId,
    required this.username,
    required this.xp,
    required this.rank,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: json['userId'] ?? '',
      username: json['username'] ?? 'Anonymous',
      xp: json['xp'] ?? 0,
      rank: json['rank'] ?? 0,
    );
  }
}

/// Leaderboard Service - Uses Server API
/// 
/// All data fetching goes through the server for security.
/// Direct Supabase access is only used for authentication.
class LeaderboardService {
  static final LeaderboardService _instance = LeaderboardService._internal();
  factory LeaderboardService() => _instance;
  LeaderboardService._internal();

  final http.Client _client = http.Client();

  /// Get authorization header if user is logged in
  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    // Add auth token if available
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    
    return headers;
  }

  /// Fetch top users by XP from server
  Future<List<LeaderboardEntry>> getGlobalLeaderboard({int limit = 10}) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/user/leaderboard?limit=$limit');
      
      final response = await _client.get(url, headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        
        if (json['success'] == true && json['data'] != null) {
          final List<dynamic> data = json['data'];
          return data.map((e) => LeaderboardEntry.fromJson(e)).toList();
        }
      }

      // Fallback to local mock on error
      return _getMockLeaderboard();
    } catch (e) {
      // Return mock data if server unavailable
      return _getMockLeaderboard();
    }
  }

  /// Sync local stats to server
  Future<bool> syncStats({
    required int totalXp,
    required int totalInterviews,
    int? currentStreak,
    String? username,
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/user/sync-stats');
      
      final response = await _client.post(
        url,
        headers: _headers,
        body: jsonEncode({
          'totalXp': totalXp,
          'totalInterviews': totalInterviews,
          'currentStreak': currentStreak ?? 0,
          'username': username,
        }),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      return false;
    }
  }

  /// Get current user's rank
  Future<int?> getMyRank() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/user/my-rank');
      
      final response = await _client.get(url, headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        
        if (json['success'] == true && json['data'] != null) {
          return json['data']['rank'] as int?;
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Local mock leaderboard (used when server unavailable)
  List<LeaderboardEntry> _getMockLeaderboard() {
    return [];
  }

  void dispose() {
    _client.close();
  }
}
