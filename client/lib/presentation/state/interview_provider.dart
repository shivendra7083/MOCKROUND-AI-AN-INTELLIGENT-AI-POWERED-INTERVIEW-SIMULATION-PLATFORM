import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../data/models/interview_model.dart';
import '../../data/models/evaluation_model.dart';
import '../../data/repositories/interview_repository.dart';
import '../../data/services/voice_service.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/subscription_service.dart';
import '../../data/services/pdf_service.dart';


/// Interview state enum for clean UI rendering
enum InterviewState {
  setup,
  loading,
  questions,
  submission,
  evaluating,
  result,
  error,
}

/// Interview provider for state management
class InterviewProvider extends ChangeNotifier {
  final InterviewRepository _repository;
  final VoiceService _voiceService = VoiceService();

  final StorageService _storageService = StorageService();

  InterviewProvider({InterviewRepository? repository})
      : _repository = repository ?? InterviewRepository() {
    _initVoiceService();
    _loadUserStats(); // Load stats on startup
  }

  // User Stats
  UserStats? _userStats;
  UserStats? get userStats => _userStats;

  Future<void> _loadUserStats() async {
    _userStats = await _storageService.getUserStats();
    notifyListeners();
  }

  /// Add XP externally (e.g., from Daily Challenge)
  Future<void> addXp(int xp) async {
    if (_userStats == null) {
      _userStats = UserStats(
        totalInterviews: 0,
        totalXp: 0,
        currentStreak: 0,
      );
    }
    _userStats!.totalXp += xp;
    await _storageService.saveUserStats(_userStats!);
    notifyListeners();
  }

  void _initVoiceService() {
    _voiceService.initialize();
    _voiceService.onSpeakingChanged = (speaking) {
      _isSpeaking = speaking;
      notifyListeners();
    };
    _voiceService.onListeningChanged = (listening) {
      _isListening = listening;
      notifyListeners();
    };
    
    // Conversational Loop Logic
    _voiceService.onSpeakingChanged = (speaking) {
      _isSpeaking = speaking;
      notifyListeners();
      
      // Auto-listen when AI stops speaking
      if (!speaking && _isConversational && _state == InterviewState.questions) {
        startVoiceAnswer();
      }
    };
  }

  // Current state
  InterviewState _state = InterviewState.setup;
  InterviewState get state => _state;

  // Error message
  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Setup form data
  String _jobRole = '';
  String get jobRole => _jobRole;

  int _experienceYears = 0;
  int get experienceYears => _experienceYears;

  String _difficulty = 'easy';
  String get difficulty => _difficulty;

  String _interviewMode = 'technical';
  String get interviewMode => _interviewMode;

  String _coachPersonality = 'friendlyCoach';
  String get coachPersonality => _coachPersonality;
  
  void setCoachPersonality(String value) {
    _coachPersonality = value;
    notifyListeners();
  }

  String? _targetCompany;
  String? get targetCompany => _targetCompany;

  String _skillsText = '';
  String get skillsText => _skillsText;
  
  // File upload state
  List<int>? _resumeBytes;
  String? _resumeFileName;
  List<int>? _jobDescriptionBytes;
  String? _jobDescriptionFileName;
  ResumeContext? _resumeContext;
  
  String? get resumeFileName => _resumeFileName;
  String? get jobDescriptionFileName => _jobDescriptionFileName;
  ResumeContext? get resumeContext => _resumeContext;
  
  // Parse skills from comma-separated text
  List<String> get selectedSkills {
    if (_skillsText.trim().isEmpty) return [];
    return _skillsText
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  // Voice state
  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;

  bool _isListening = false;
  bool get isListening => _isListening;

  String _voiceLocale = 'en-IN';
  String get voiceLocale => _voiceLocale;

  // Voice service access
  VoiceService get voiceService => _voiceService;

  // Interview data
  String? _interviewId;
  String? get interviewId => _interviewId;

  List<Question> _questions = [];
  List<Question> get questions => List.unmodifiable(_questions);

  // Answers (questionId -> answer)
  final Map<String, String> _answers = {};
  Map<String, String> get answers => Map.unmodifiable(_answers);

  // Current question index
  int _currentQuestionIndex = 0;
  int get currentQuestionIndex => _currentQuestionIndex;

  // Evaluation result
  EvaluationResponse? _result;
  EvaluationResponse? get result => _result;

  // Suggested skills (for placeholder hint)
  static const String skillsHint = 'e.g., React, JavaScript, TypeScript, Node.js';

  // Experience options (0 = Fresher)
  static const int minExperience = 0;
  static const int maxExperience = 25;
  
  // Get experience display label
  static String getExperienceLabel(int years) {
    if (years == 0) return 'Fresher';
    return '$years ${years == 1 ? 'Year' : 'Years'}';
  }

  // Difficulty options
  static const List<String> difficultyOptions = ['easy', 'medium', 'hard'];

  // Interview mode options
  static const List<String> modeOptions = ['technical', 'hr', 'behavioral', 'scenario', 'mba', 'fresher', 'corporate_comm'];

  // --- Conversational Mode ---
  bool _isConversational = false; // Default to false
  bool get isConversational => _isConversational;

  void toggleConversationalMode() {
    _isConversational = !_isConversational;
    notifyListeners();
    
    // If turned on and current state is questions, speak current question
    if (_isConversational && _state == InterviewState.questions && currentQuestion != null) {
      speakCurrentQuestion();
    } else {
      stopSpeaking();
      stopVoiceAnswer();
    }
  }

  // --- Form Setters ---

  void setJobRole(String value) {
    _jobRole = value;
    notifyListeners();
  }

  void setExperienceYears(int value) {
    _experienceYears = value;
    notifyListeners();
  }

  void setDifficulty(String value) {
    _difficulty = value;
    notifyListeners();
  }

  void setInterviewMode(String value) {
    _interviewMode = value;
    notifyListeners();
  }

  void setTargetCompany(String? value) {
    _targetCompany = value;
    notifyListeners();
  }

  void setSkillsText(String value) {
    _skillsText = value;
    notifyListeners();
  }

  Future<void> setResumeFile(List<int>? bytes, String? fileName) async {
    _resumeBytes = bytes;
    _resumeFileName = fileName;
    _resumeContext = null;
    
    // Extract detailed resume context if bytes are available
    if (bytes != null) {
      _resumeContext = await PdfService().extractResumeContext(bytes);
      
      if (_resumeContext != null && _resumeContext!.skills.isNotEmpty) {
        // Merge extracted skills with existing
        final currentSkills = selectedSkills.toSet();
        currentSkills.addAll(_resumeContext!.skills);
        _skillsText = currentSkills.join(', ');
      }
      
      // Auto-set experience if detected
      if (_resumeContext?.yearsExperience != null && _experienceYears == 0) {
        _experienceYears = _resumeContext!.yearsExperience!;
      }
    }
    
    notifyListeners();
  }

  void setJobDescriptionFile(List<int>? bytes, String? fileName) {
    _jobDescriptionBytes = bytes;
    _jobDescriptionFileName = fileName;
    notifyListeners();
  }

  void clearResumeFile() {
    _resumeBytes = null;
    _resumeFileName = null;
    notifyListeners();
  }

  void clearJobDescriptionFile() {
    _jobDescriptionBytes = null;
    _jobDescriptionFileName = null;
    notifyListeners();
  }

  // --- Voice Controls ---

  /// Speak the current question aloud
  Future<void> speakCurrentQuestion() async {
    final question = currentQuestion;
    if (question == null) return;
    
    await _voiceService.speak(question.question);
    
    // In conversational mode, wait for speech to finish then listen
    // This logic relies on _voiceService.onSpeakingChanged callback
    // defined in init
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    await _voiceService.stop();
  }

  /// Start listening for voice answer
  Future<void> startVoiceAnswer() async {
    await _voiceService.startListening(
      onResult: (text) {
        // Append to current answer
        if (currentQuestion != null) {
          final questionId = currentQuestion!.questionId;
          final existingAnswer = _answers[questionId] ?? '';
          // If existing answer exists and this is new text, append
          if (existingAnswer.isNotEmpty && !text.startsWith(existingAnswer)) {
            _answers[questionId] = '$existingAnswer $text';
          } else {
            _answers[questionId] = text;
          }
          notifyListeners();
        }
      },
    );
  }

  /// Stop listening
  Future<void> stopVoiceAnswer() async {
    await _voiceService.stopListening();
  }

  /// Set voice locale
  Future<void> setVoiceLocale(String locale) async {
    _voiceLocale = locale;
    await _voiceService.setLocale(locale);
    notifyListeners();
  }

  // --- Validation ---

  bool get isFormValid {
    // Only job role is strictly required
    return _jobRole.trim().isNotEmpty;
  }

  // --- Interview Flow ---

  /// Start a new interview
  Future<void> startInterview() async {
    // 1. Check Subscription Limit
    if (!SubscriptionService().isPro) {
      if (_userStats != null && _userStats!.lastInterviewDate != null) {
        final now = DateTime.now();
        final last = _userStats!.lastInterviewDate!;
        
        // Check if last interview was today
        bool isSameDay = now.year == last.year && now.month == last.month && now.day == last.day;
        
        if (isSameDay) {
          _errorMessage = "Free tier limit reached. Subscribe to MockRound Pro for unlimited interviews.";
          _state = InterviewState.error;
          notifyListeners();
          return;
        }
      }
    }

    if (!isFormValid) return;

    _state = InterviewState.loading;
    _errorMessage = null;
    notifyListeners();

    // Use upload endpoint if files are provided
    final hasFiles = _resumeBytes != null || _jobDescriptionBytes != null;
    
    final response = hasFiles
        ? await _repository.startInterviewWithUploads(
            jobRole: _jobRole.trim(),
            skills: selectedSkills,
            experienceYears: _experienceYears,
            difficulty: _difficulty,
            interviewMode: _interviewMode,
            resumeBytes: _resumeBytes,
            resumeFileName: _resumeFileName,
            jobDescriptionBytes: _jobDescriptionBytes,
            jobDescriptionFileName: _jobDescriptionFileName,
          )
        : await _repository.startInterview(
            jobRole: _jobRole.trim(),
            skills: selectedSkills,
            experienceYears: _experienceYears,
            difficulty: _difficulty,
            interviewMode: _interviewMode,
          );

    if (response.isSuccess && response.data != null) {
      _interviewId = response.data!.interviewId;
      _questions = response.data!.questions;
      _currentQuestionIndex = 0;
      _answers.clear();
      _answers.clear();
      _state = InterviewState.questions;
      
      // Auto-speak first question in conversational mode
      if (_isConversational) {
        // Small delay to ensure state transition
        Future.delayed(const Duration(milliseconds: 500), () {
          speakCurrentQuestion();
        });
      }
    } else {
      _errorMessage = response.error ?? 'Failed to start interview';
      _state = InterviewState.error;
    }
    notifyListeners();
  }

  /// Get current question
  Question? get currentQuestion {
    if (_questions.isEmpty || _currentQuestionIndex >= _questions.length) {
      return null;
    }
    return _questions[_currentQuestionIndex];
  }

  /// Get answer for current question
  String get currentAnswer {
    return _answers[currentQuestion?.questionId] ?? '';
  }

  /// Update answer for current question
  void updateCurrentAnswer(String answer) {
    if (currentQuestion != null) {
      _answers[currentQuestion!.questionId] = answer;
      notifyListeners();
    }
  }

  /// Go to next question
  void nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      // Stop listening first
      stopVoiceAnswer();
      
      // In conversational mode, speak acknowledgment then next question
      if (_isConversational) {
        _voiceService.speakAcknowledgment(onComplete: () {
          _currentQuestionIndex++;
          notifyListeners();
          
          // Small delay before next question for natural pacing
          Future.delayed(const Duration(milliseconds: 300), () {
            speakCurrentQuestion();
          });
        });
      } else {
        _currentQuestionIndex++;
        notifyListeners();
      }
    } else {
      // Reached end, go to submission
      if (_isConversational) {
        _voiceService.speak("Great! You've completed all questions. Let's review your answers.");
      }
      _state = InterviewState.submission;
      notifyListeners();
    }
  }


  /// Skip current question (store null/N/A)
  void skipQuestion() {
    if (currentQuestion != null) {
      _answers[currentQuestion!.questionId] = ''; // Empty = skipped
    }
    nextQuestion();
  }

  /// Go to previous question
  void previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      notifyListeners();
    }
  }

  /// Navigate to specific question
  void goToQuestion(int index) {
    if (index >= 0 && index < _questions.length) {
      _currentQuestionIndex = index;
      _state = InterviewState.questions;
      notifyListeners();
    }
  }

  /// Go back from submission to review
  void goBackToReview() {
    _state = InterviewState.questions;
    notifyListeners();
  }

  // --- Answer Statistics ---

  int get attemptedCount {
    return _answers.entries.where((e) => e.value.trim().isNotEmpty).length;
  }

  int get skippedCount {
    return _questions.length - attemptedCount;
  }

  bool isQuestionAnswered(String questionId) {
    final answer = _answers[questionId];
    return answer != null && answer.trim().isNotEmpty;
  }

  // --- Evaluation ---

  /// Submit for evaluation
  Future<void> submitForEvaluation() async {
    if (_interviewId == null) return;

    _state = InterviewState.evaluating;
    _errorMessage = null;
    notifyListeners();

    // Build answered questions with centralized normalization
    final answeredQuestions = _questions.map((q) {
      final answer = _answers[q.questionId];
      // Normalize: empty or null becomes null, which AnsweredQuestion converts to 'N/A'
      return AnsweredQuestion(
        questionId: q.questionId,
        question: q.question,
        userAnswer: (answer != null && answer.trim().isNotEmpty) ? answer.trim() : null,
      );
    }).toList();

    final response = await _repository.evaluateInterview(
      interviewId: _interviewId!,
      jobRole: _jobRole,
      difficulty: _difficulty,
      interviewMode: _interviewMode,
      questions: answeredQuestions,
    );

    if (response.isSuccess && response.data != null) {
      _result = response.data;
      _state = InterviewState.result;
      
      // Save result to local storage
      await _saveInterviewResult(response.data!);
    } else {
      _errorMessage = response.error ?? 'Failed to evaluate interview';
      _state = InterviewState.error;
    }
    notifyListeners();
  }

  Future<void> _saveInterviewResult(EvaluationResponse result) async {
    // Update stats
    if (_userStats != null) {
      _userStats!.totalInterviews++;
      _userStats!.totalXp += (result.overallPercentage * 10).toInt(); // 10 XP per percentage point
      
      // Simple streak logic: if last interview was yesterday, increment streak.
      // If today, keep same. If older, reset to 1.
      final now = DateTime.now();
      if (_userStats!.lastInterviewDate != null) {
        final last = _userStats!.lastInterviewDate!;
        final difference = DateTime(now.year, now.month, now.day)
            .difference(DateTime(last.year, last.month, last.day))
            .inDays;
            
        if (difference == 1) {
          _userStats!.currentStreak++;
        } else if (difference > 1) {
          _userStats!.currentStreak = 1;
        }
        // If difference == 0 (same day), do nothing/keep streak
      } else {
        _userStats!.currentStreak = 1;
      }
      _userStats!.lastInterviewDate = now;
      
      await _storageService.saveUserStats(_userStats!);
    }

    // Add to history
    final session = InterviewSession(
      id: _interviewId!,
      date: DateTime.now().toIso8601String(),
      jobRole: _jobRole,
      overallScore: result.overallPercentage.toInt(),
      result: result,
    );
    await _storageService.addInterviewSession(session);
  }

  // --- Retry ---

  /// Reset to setup screen for new interview
  void resetToSetup() {
    _state = InterviewState.setup;
    _interviewId = null;
    _questions = [];
    _answers.clear();
    _currentQuestionIndex = 0;
    _result = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Retry only unanswered questions
  void retryUnanswered() {
    if (_result == null) return;

    // Find unanswered question IDs
    final unansweredIds = _result!.questionWiseEvaluation
        .where((q) => q.userAnswer == 'N/A' || q.userAnswer.isEmpty)
        .map((q) => q.questionId)
        .toSet();

    if (unansweredIds.isEmpty) {
      // All answered, just go back to questions
      resetToSetup();
      return;
    }

    // Keep only unanswered questions
    _questions = _questions.where((q) => unansweredIds.contains(q.questionId)).toList();
    _answers.clear();
    _currentQuestionIndex = 0;
    _result = null;
    _state = InterviewState.questions;
    notifyListeners();
  }

  /// Retry from error state
  void retryFromError() {
    if (_state == InterviewState.error) {
      if (_interviewId != null && _questions.isNotEmpty) {
        // Was in the middle of interview, go back to questions
        _state = InterviewState.questions;
      } else {
        // Was starting interview, go back to setup
        _state = InterviewState.setup;
      }
      _errorMessage = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }
}
