import 'dart:async';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';

/// Gemini Voice Service for AI-powered interview conversations
/// Uses Gemini 2.5 Flash for fast, intelligent responses
class GeminiVoiceService extends ChangeNotifier {
  static const String _modelId = 'gemini-2.0-flash';
  
  GenerativeModel? _model;
  ChatSession? _chatSession;
  bool _isInitialized = false;
  bool _isProcessing = false;
  String? _lastResponse;
  String? _error;

  // Interview context
  String? _jobRole;
  String? _difficulty;
  List<String>? _skills;

  bool get isInitialized => _isInitialized;
  bool get isProcessing => _isProcessing;
  String? get lastResponse => _lastResponse;
  String? get error => _error;

  /// Initialize with Gemini API key
  Future<void> initialize(String apiKey) async {
    try {
      _model = GenerativeModel(
        model: _modelId,
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topP: 0.9,
          maxOutputTokens: 1024,
        ),
      );
      _isInitialized = true;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to initialize Gemini: $e';
      notifyListeners();
    }
  }

  /// Start an interview session with context
  Future<void> startInterviewSession({
    required String jobRole,
    required String difficulty,
    List<String>? skills,
    String? targetCompany,
  }) async {
    if (!_isInitialized || _model == null) {
      _error = 'Gemini not initialized';
      notifyListeners();
      return;
    }

    _jobRole = jobRole;
    _difficulty = difficulty;
    _skills = skills;

    // Create system prompt for interviewer persona
    final systemPrompt = '''
You are an expert technical interviewer conducting a $difficulty-level interview for a $jobRole position${targetCompany != null ? ' at $targetCompany' : ''}.

Your traits:
- Professional but friendly demeanor
- Ask one clear question at a time
- Provide brief, encouraging feedback
- Challenge the candidate appropriately for the difficulty level
${skills != null && skills.isNotEmpty ? '- Focus on these skills: ${skills.join(", ")}' : ''}
${targetCompany != null ? '- Use $targetCompany\'s interview style and culture' : ''}

Keep responses concise (2-3 sentences for feedback, 1-2 sentences for questions).
Start by introducing yourself and asking the first interview question.
''';

    _chatSession = _model!.startChat(history: [
      Content.text(systemPrompt),
    ]);

    // Get initial greeting/question
    await _sendMessage('Start the interview.');
  }

  /// Send a message and get AI response
  Future<String?> sendMessage(String userMessage) async {
    return _sendMessage(userMessage);
  }

  Future<String?> _sendMessage(String message) async {
    if (_chatSession == null) {
      _error = 'No active session';
      notifyListeners();
      return null;
    }

    try {
      _isProcessing = true;
      _error = null;
      notifyListeners();

      final response = await _chatSession!.sendMessage(Content.text(message));
      _lastResponse = response.text;
      
      _isProcessing = false;
      notifyListeners();
      
      return _lastResponse;
    } catch (e) {
      _error = 'Failed to get response: $e';
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  /// Get AI feedback on an answer
  Future<String?> evaluateAnswer(String question, String answer) async {
    final prompt = '''
The candidate just answered:
Question: "$question"
Answer: "$answer"

Provide brief feedback (1-2 sentences) and then ask the next interview question.
''';
    return _sendMessage(prompt);
  }

  /// End the interview session
  void endSession() {
    _chatSession = null;
    _lastResponse = null;
    notifyListeners();
  }

  /// Dispose resources
  @override
  void dispose() {
    endSession();
    super.dispose();
  }
}
