import 'package:shared_preferences/shared_preferences.dart';

class CoachService {
  static const String _lastSessionDateKey = 'coach_last_session_date';
  static const String _sessionsTodayKey = 'coach_sessions_today';
  static const String _freeTierLimitKey = 'coach_free_tier_limit';

  /// Get the number of sessions used today
  Future<int> getSessionsToday() async {
    final prefs = await SharedPreferences.getInstance();
    final lastDate = prefs.getString(_lastSessionDateKey);
    final today = DateTime.now().toIso8601String().split('T')[0];

    if (lastDate != today) {
      // Reset for a new day
      await prefs.setString(_lastSessionDateKey, today);
      await prefs.setInt(_sessionsTodayKey, 0);
      return 0;
    }

    return prefs.getInt(_sessionsTodayKey) ?? 0;
  }

  /// Increment the daily session count
  Future<void> incrementSessionsToday() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionsToday = await getSessionsToday();
    await prefs.setInt(_sessionsTodayKey, sessionsToday + 1);
  }

  /// Can start a free session?
  Future<bool> canStartFreeSession() async {
    final prefs = await SharedPreferences.getInstance();
    final limit = prefs.getInt(_freeTierLimitKey) ?? 1; // Default to 1 per day for free users
    final sessionsToday = await getSessionsToday();
    return sessionsToday < limit;
  }
}
