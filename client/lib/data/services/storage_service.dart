import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/evaluation_model.dart';
import '../../data/services/leaderboard_service.dart';
import '../../data/services/api_service.dart';

class StorageService {
  static const String _keyUserStats = 'user_stats';
  static const String _keyHistory = 'interview_history';

  // Singleton pattern
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();
  
  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
  }

  // --- User Stats ---
  
  Future<UserStats> getUserStats() async {
    await init();
    final String? data = _prefs.getString(_keyUserStats);
    if (data == null) {
      return UserStats.initial();
    }
    return UserStats.fromJson(jsonDecode(data));
  }

  Future<void> saveUserStats(UserStats stats) async {
    await init();
    await _prefs.setString(_keyUserStats, jsonEncode(stats.toJson()));
    
    // Sync to cloud (non-blocking)
    LeaderboardService().syncStats(
      totalXp: stats.totalXp,
      totalInterviews: stats.totalInterviews,
      currentStreak: stats.currentStreak,
    );
  }

  // --- Interview History ---

  // --- Interview History ---

  Future<List<InterviewSession>> getHistory() async {
    // Try API first
    final apiResponse = await ApiService().getHistory();
    
    if (apiResponse.isSuccess && apiResponse.data != null) {
      final history = apiResponse.data!
          .map((e) => InterviewSession.fromJson(e))
          .toList();
      
      // Update local cache
      await _saveHistoryToLocal(history);
      
      return history;
    }
    
    // Fallback to local storage
    return _getLocalHistory();
  }

  Future<void> addInterviewSession(InterviewSession session) async {
    // Optimistic update: Save locally first
    final currentList = await _getLocalHistory();
    currentList.insert(0, session);
    await _saveHistoryToLocal(currentList);

    // Sync to backend
    await ApiService().saveHistory(session.toJson());
  }

  Future<List<InterviewSession>> _getLocalHistory() async {
    await init();
    final List<String>? data = _prefs.getStringList(_keyHistory);
    if (data == null) return [];
    
    return data
        .map((e) => InterviewSession.fromJson(jsonDecode(e)))
        .toList(); // Already stored as list, maybe reversed logic needed? 
        // We usually store appended. But _saveHistoryToLocal typically overwrites.
        // Let's assume standard storage.
  }

  Future<void> _saveHistoryToLocal(List<InterviewSession> sessions) async {
    await init();
    await _prefs.setStringList(
      _keyHistory, 
      sessions.map((e) => jsonEncode(e.toJson())).toList()
    );
  }
}

class UserStats {
  int totalXp;
  int currentStreak;
  int totalInterviews;
  DateTime? lastInterviewDate;

  UserStats({
    required this.totalXp,
    required this.currentStreak,
    required this.totalInterviews,
    this.lastInterviewDate,
  });

  factory UserStats.initial() {
    return UserStats(
      totalXp: 0, 
      currentStreak: 0, 
      totalInterviews: 0
    );
  }

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalXp: json['totalXp'] ?? 0,
      currentStreak: json['currentStreak'] ?? 0,
      totalInterviews: json['totalInterviews'] ?? 0,
      lastInterviewDate: json['lastInterviewDate'] != null 
          ? DateTime.parse(json['lastInterviewDate']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalXp': totalXp,
      'currentStreak': currentStreak,
      'totalInterviews': totalInterviews,
      'lastInterviewDate': lastInterviewDate?.toIso8601String(),
    };
  }
}

class InterviewSession {
  final String id;
  final String date;
  final String jobRole;
  final int overallScore;
  final EvaluationResponse result;

  InterviewSession({
    required this.id,
    required this.date,
    required this.jobRole,
    required this.overallScore,
    required this.result,
  });

  factory InterviewSession.fromJson(Map<String, dynamic> json) {
    return InterviewSession(
      id: json['id'],
      date: json['date'],
      jobRole: json['jobRole'],
      overallScore: json['overallScore'],
      result: EvaluationResponse.fromJson(json['result']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'jobRole': jobRole,
      'overallScore': overallScore,
      'result': result.toJson(),
    };
  }
}
