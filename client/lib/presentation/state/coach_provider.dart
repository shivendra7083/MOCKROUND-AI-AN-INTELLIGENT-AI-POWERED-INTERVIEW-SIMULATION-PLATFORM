import 'package:flutter/material.dart';
import '../../data/services/api_service.dart';
import '../../data/services/coach_service.dart';
import '../../data/services/subscription_service.dart';
import '../../data/models/coaching_model.dart';
import '../../data/services/voice_service.dart';

enum CoachState {
  idle,
  loading,
  active,
  evaluating,
  result,
  error
}

class CoachProvider extends ChangeNotifier {
  final ApiService _apiService;
  final CoachService _coachService;
  final VoiceService _voiceService = VoiceService();

  CoachProvider({ApiService? apiService, CoachService? coachService})
      : _apiService = apiService ?? ApiService(),
        _coachService = coachService ?? CoachService() {
    _initVoiceService();
  }

  void _initVoiceService() {
    _voiceService.initialize();
    _voiceService.onSpeakingChanged = (speaking) {
      _isSpeaking = speaking;
      notifyListeners();
      
      // Auto-listen when AI stops speaking in an active session
      if (!speaking && _state == CoachState.active) {
        startListening();
      }
    };
    _voiceService.onListeningChanged = (listening) {
      _isListening = listening;
      notifyListeners();
    };
  }

  CoachState _state = CoachState.idle;
  CoachState get state => _state;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;

  bool _isListening = false;
  bool get isListening => _isListening;

  CoachPersonality _personality = CoachPersonality.friendlyCoach;
  CoachPersonality get personality => _personality;

  String _transcript = '';
  String get transcript => _transcript;

  CoachingSession? _lastSession;
  CoachingSession? get lastSession => _lastSession;

  List<Homework> _homeworkList = [];
  List<Homework> get homeworkList => List.unmodifiable(_homeworkList);

  int _communicationScore = 0;
  int get communicationScore => _communicationScore;

  int _disciplineScore = 0;
  int get disciplineScore => _disciplineScore;

  int _growthPercent = 0;
  int get growthPercent => _growthPercent;

  String _interviewReadinessLevel = 'Beginner';
  String get interviewReadinessLevel => _interviewReadinessLevel;

  // Set personality
  void setPersonality(CoachPersonality p) {
    _personality = p;
    notifyListeners();
  }

  /// Fetch initial user stats for coaching
  Future<void> loadCoachData() async {
    _state = CoachState.loading;
    notifyListeners();

    await Future.wait([
      fetchScores(),
      fetchHomework(),
    ]);

    _state = CoachState.idle;
    notifyListeners();
  }

  Future<void> fetchScores() async {
    final response = await _apiService.getCoachScores();
    if (response.isSuccess && response.data != null) {
      _communicationScore = response.data!['communication_score'] ?? 0;
      _disciplineScore = response.data!['discipline_score'] ?? 0;
      _growthPercent = response.data!['growth_percent'] ?? 0;
      _interviewReadinessLevel = response.data!['interview_readiness_level'] ?? 'Beginner';
      notifyListeners();
    }
  }

  Future<void> fetchHomework() async {
    final response = await _apiService.getHomework();
    if (response.isSuccess) {
      _homeworkList = response.data ?? [];
      notifyListeners();
    }
  }

  Future<void> completeHomework(String homeworkId) async {
    final response = await _apiService.completeHomework(homeworkId);
    if (response.isSuccess) {
      // update local list
      final index = _homeworkList.indexWhere((h) => h.id == homeworkId);
      if (index >= 0) {
        _homeworkList[index] = Homework(
          id: _homeworkList[index].id,
          sessionId: _homeworkList[index].sessionId,
          taskType: _homeworkList[index].taskType,
          taskDescription: _homeworkList[index].taskDescription,
          status: 'completed',
          assignedAt: _homeworkList[index].assignedAt,
        );
        notifyListeners();
      }
      fetchScores(); // refresh discipline score
    }
  }

  /// Start a new coaching session
  Future<void> startSession(String userName) async {
    _state = CoachState.loading;
    _errorMessage = null;
    _transcript = '';
    notifyListeners();

    // Enforce limits for free users
    if (!SubscriptionService().isPro) {
       final canStart = await _coachService.canStartFreeSession();
       if (!canStart) {
          _errorMessage = "Daily free session limit reached. Subscribe to Pro for unlimited AI Coach sessions.";
          _state = CoachState.error;
          notifyListeners();
          return;
       }
    }

    final response = await _apiService.startCoachSession(_personality.name, userName);
    
    if (response.isSuccess && response.data != null) {
      _state = CoachState.active;
      notifyListeners();
      
      final greeting = response.data!['greeting'] ?? 'Hello!';
      
      // Speak greeting
      await _voiceService.speak(greeting);
    } else {
      _errorMessage = response.error ?? 'Failed to start session';
      _state = CoachState.error;
      notifyListeners();
    }
  }

  void startListening() {
    _voiceService.startListening(
      onResult: (text) {
         if (text.isNotEmpty) {
           _transcript += " $text";
           notifyListeners();
         }
      }
    );
  }

  void stopListening() {
    _voiceService.stopListening();
  }

  Future<void> endSession() async {
    stopListening();
    _state = CoachState.evaluating;
    notifyListeners();

    await _coachService.incrementSessionsToday();

    // Evaluate
    final response = await _apiService.evaluateCoachSession(_transcript.trim(), _personality.name, 60);

    if (response.isSuccess && response.data != null) {
      _lastSession = response.data;
      _state = CoachState.result;
      
      // reload homework and scores
      fetchScores();
      fetchHomework();
    } else {
      _errorMessage = response.error ?? 'Failed to evaluate session';
      _state = CoachState.error;
    }
    notifyListeners();
  }

  void resetSession() {
    _state = CoachState.idle;
    _errorMessage = null;
    _transcript = '';
    _lastSession = null;
    notifyListeners();
  }
}
