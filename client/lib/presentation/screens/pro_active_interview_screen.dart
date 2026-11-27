import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../core/theme/app_theme.dart';

class ProActiveInterviewScreen extends StatefulWidget {
  final String systemPrompt;
  final String sessionId;
  final String interviewer; // emma | john
  final String roundType; // Behavioral | Coding | System Design

  const ProActiveInterviewScreen({
    required this.systemPrompt,
    required this.sessionId,
    required this.interviewer,
    required this.roundType,
    super.key,
  });

  @override
  State<ProActiveInterviewScreen> createState() => _ProActiveInterviewScreenState();
}

enum VoiceState { initializing, listening, processing, speaking, error, finished }

class _ProActiveInterviewScreenState extends State<ProActiveInterviewScreen> {
  // gemini-2.0-flash is the latest stable high-speed model
  static const String _conversationModel = 'gemini-2.0-flash';
  static const String _judgeModel = 'gemini-2.0-flash';
  static const String _analysisModel = 'gemini-2.0-flash';

  // Voice Services
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  
  // AI
  late GenerativeModel _model;
  late ChatSession _chat;
  
  // State
  VoiceState _state = VoiceState.initializing;
  String _visualText = "Initializing Interface...";
  List<Map<String, String>> _transcript = [];
  int _sessionDuration = 0;
  bool _isMuted = false;
  bool _isDisposed = false;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _reportData;

  // Coding State
  final TextEditingController _codeController = TextEditingController();
  String _consoleOutput = "";
  bool _isJudgeRunning = false;
  bool _showCodeEditor = false;

  // Timer
  DateTime? _sessionStartTime;

  final Map<String, dynamic> _interviewerData = {
    'emma': {
      'name': 'Dr. Emma',
      'image': 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=800&h=600&fit=crop&crop=top',
    },
    'john': {
      'name': 'Dr. John',
      'image': 'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=800&h=600&fit=crop&crop=top',
    }
  };

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.isEmpty) throw Exception("GEMINI_API_KEY missing");
      
      _model = GenerativeModel(
        model: _conversationModel,
        apiKey: apiKey,
        systemInstruction: Content.system(widget.systemPrompt),
      );
      _chat = _model.startChat();

      _flutterTts = FlutterTts();
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.48);
      
      _flutterTts.setCompletionHandler(() {
        if (!_isDisposed && _state != VoiceState.finished) _startListening();
      });

      _speech = stt.SpeechToText();
      bool available = await _speech.initialize();
      if (!available) throw Exception("Microphone not available");

      if (mounted) {
        setState(() => _state = VoiceState.processing);
        _sessionStartTime = DateTime.now();
        await Future.delayed(const Duration(milliseconds: 1000));
        _startInterview();
        _startTimer();
      }
    } catch (e) {
      if (mounted) setState(() { _state = VoiceState.error; _visualText = "Error: $e"; });
    }
  }

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (_isDisposed || _state == VoiceState.finished) return false;
      if (mounted) setState(() { _sessionDuration = DateTime.now().difference(_sessionStartTime!).inSeconds; });
      return true;
    });
  }

  Future<void> _startInterview() async {
    await _sendMessage("Begin the interview.");
  }

  Future<void> _sendMessage(String text, {bool hidden = true}) async {
    if (!hidden) {
      setState(() {
        _transcript.add({'role': 'You', 'text': text});
        _state = VoiceState.processing;
        _visualText = "Thinking...";
      });
    }

    try {
      final response = await _chat.sendMessage(Content.text(text));
      final aiText = response.text ?? "I didn't catch that.";
      
      if (mounted && !_isDisposed) {
        setState(() {
          _transcript.add({'role': 'Interviewer', 'text': aiText});
          _state = VoiceState.speaking;
          _visualText = aiText;
        });
        _speak(aiText);
      }
    } catch (e) {
      if (mounted) setState(() { _state = VoiceState.error; _visualText = "Error: $e"; });
    }
  }

  Future<void> _speak(String text) async {
    if (!_isMuted) await _flutterTts.speak(text);
    else if (!_isDisposed && _state != VoiceState.finished) _startListening();
  }

  void _startListening() async {
    if (_state == VoiceState.speaking || _state == VoiceState.processing || _state == VoiceState.finished) return;
    setState(() { _state = VoiceState.listening; _visualText = "Listening..."; });
    await _speech.listen(
      onResult: (result) {
        if (result.finalResult) _sendMessage(result.recognizedWords, hidden: false);
        else if (mounted) setState(() => _visualText = result.recognizedWords);
      },
    );
  }

  /// AI Judge Logic for Coding Rounds
  Future<void> _executeJudge() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() { _isJudgeRunning = true; _consoleOutput = "Judging Solution..."; });

    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      final judgeModel = GenerativeModel(model: _judgeModel, apiKey: apiKey!);
      
      final prompt = '''You are a strict technical judge.
Evaluate the following code based on efficiency, correctness, and best practices.

CODE:
$code

Return a brief (2-3 sentence) technical evaluation and a status (Accepted/Review Required).''';

      final response = await judgeModel.generateContent([Content.text(prompt)]);
      setState(() {
         _consoleOutput = response.text ?? "No evaluation data.";
         _isJudgeRunning = false;
      });
      
      // Let the interviewer know code was submitted
      _sendMessage("I have just submitted my code. Here is the judge's feedback: ${response.text}");

    } catch (e) {
      setState(() { _consoleOutput = "Judge Error: $e"; _isJudgeRunning = false; });
    }
  }

  void _stopSession() async {
    if (_state == VoiceState.finished) { Navigator.of(context).pop(); return; }
    _flutterTts.stop();
    _speech.stop();
    setState(() { _state = VoiceState.finished; _isAnalyzing = true; });
    await _generateFeedback();
  }

  Future<void> _generateFeedback() async {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      final model = GenerativeModel(model: _conversationModel, apiKey: apiKey!);
      final txText = _transcript.map((t) => "${t['role']}: ${t['text']}").join('\n');
      final prompt = '''Analyze this interview transcript for a ${widget.roundType} round.
Transcript:
$txText

Return JSON: {"score":0,"feedback":"","strengths":[],"improvements":[]}''';

      final response = await model.generateContent([Content.text(prompt)]);
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response.text!);
      if (jsonMatch != null) {
        setState(() { _reportData = jsonDecode(jsonMatch.group(0)!); _isAnalyzing = false; });
      }
    } catch (e) {
      setState(() { _reportData = {'score':0, 'feedback':'Error.', 'strengths':[], 'improvements':[]}; _isAnalyzing = false; });
    }
  }

  @override
  void dispose() { _isDisposed = true; _flutterTts.stop(); _speech.stop(); _codeController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_state == VoiceState.finished && _reportData != null) return _buildReportCard();

    final interviewer = _interviewerData[widget.interviewer];

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: widget.roundType == 'Coding' && _showCodeEditor 
                ? _buildCodingRoom() 
                : _buildVoiceRoom(interviewer),
            ),
            _buildControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildLiveBadge(),
          _buildTimerDisplay(),
          IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: _stopSession),
        ],
      ),
    );
  }

  Widget _buildLiveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red),
      ),
      child: Row(
        children: [
          const Icon(Icons.fiber_manual_record, color: Colors.red, size: 12).animate(onPlay:(c)=>c.repeat()).fadeIn().fadeOut(delay: 1.seconds),
          const SizedBox(width: 8),
          const Text('LIVE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay() {
    return Text(
      '${(_sessionDuration ~/ 60).toString().padLeft(2, '0')}:${(_sessionDuration % 60).toString().padLeft(2, '0')}',
      style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildVoiceRoom(dynamic interviewer) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(
           radius: 80,
           backgroundImage: NetworkImage(interviewer['image']),
           child: Container(
             decoration: BoxDecoration(
               shape: BoxShape.circle,
               border: Border.all(color: _state == VoiceState.speaking ? Colors.green : Colors.transparent, width: 4),
             ),
           ),
        ).animate(target: _state == VoiceState.speaking ? 1 : 0).scale(begin: const Offset(1,1), end: const Offset(1.1, 1.1), duration: 500.ms, curve: Curves.easeInOut),
        const SizedBox(height: 20),
        Text(interviewer['name'], style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 40),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(_visualText, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 18)),
        ),
      ],
    );
  }

  Widget _buildCodingRoom() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _codeController,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 14),
                decoration: const InputDecoration(contentPadding: EdgeInsets.all(16), border: InputBorder.none, hintText: '// Write your solution here...'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
             height: 100,
             width: double.infinity,
             padding: const EdgeInsets.all(12),
             decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
             child: SingleChildScrollView(child: Text(_consoleOutput, style: const TextStyle(color: Colors.green, fontSize: 12, fontFamily: 'monospace'))),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(icon: Icon(_isMuted ? Icons.volume_off : Icons.volume_up, color: Colors.white54), onPressed: () => setState(() => _isMuted = !_isMuted)),
          const SizedBox(width: 24),
          if (widget.roundType == 'Coding') 
            IconButton(icon: Icon(_showCodeEditor ? Icons.chat_bubble : Icons.code, color: Colors.white54), onPressed: () => setState(() => _showCodeEditor = !_showCodeEditor)),
          const SizedBox(width: 24),
          FloatingActionButton(backgroundColor: Colors.red, child: const Icon(Icons.call_end), onPressed: _stopSession),
          const SizedBox(width: 24),
          if (_showCodeEditor && widget.roundType == 'Coding')
            IconButton(icon: Icon(Icons.send, color: _isJudgeRunning ? Colors.grey : Colors.green), onPressed: _isJudgeRunning ? null : _executeJudge),
          if (!_showCodeEditor)
            IconButton(icon: const Icon(Icons.history, color: Colors.white54), onPressed: _showTranscript),
        ],
      ),
    );
  }

  /// Same as before, summarized for brevity
  Widget _buildReportCard() {
     return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Interview Results'), backgroundColor: Colors.transparent),
        body: _isAnalyzing ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
             Text('Overall Score: ${_reportData?['score']}%', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
             const SizedBox(height: 20),
             Text(_reportData?['feedback'] ?? '', style: const TextStyle(color: Colors.white70)),
             // ... strengths/improvements lists ...
          ]),
        ),
     );
  }

  void _showTranscript() {
    showModalBottomSheet(context: context, builder: (ctx) => Container(
      color: const Color(0xFF1A1A2E),
      child: ListView.builder(
        itemCount: _transcript.length,
        itemBuilder: (c, i) => ListTile(
          title: Text(_transcript[i]['role']!, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
          subtitle: Text(_transcript[i]['text']!, style: const TextStyle(color: Colors.white70)),
        ),
      ),
    ));
  }
}
