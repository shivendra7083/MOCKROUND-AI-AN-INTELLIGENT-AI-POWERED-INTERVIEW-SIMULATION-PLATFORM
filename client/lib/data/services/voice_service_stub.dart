import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

/// Voice service for TTS and STT functionality on mobile platforms
class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  final SpeechToText _speechToText = SpeechToText();

  bool _isInitialized = false;
  bool _isTtsReady = false;
  bool _isSttReady = false;

  // State
  bool _isSpeaking = false;
  bool _isListening = false;
  String _currentLocale = 'en-IN'; // Indian English default

  // Callbacks
  Function(bool)? onSpeakingChanged;
  Function(bool)? onListeningChanged;
  Function(String)? onTranscriptionResult;
  Function(String)? onError;

  // Getters
  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get currentLocale => _currentLocale;

  /// Available voice locales
  static const Map<String, String> availableLocales = {
    'en-IN': 'Indian English',
    'en-US': 'US English',
    'en-GB': 'British English',
    'en-AU': 'Australian English',
  };

  /// Acknowledgment phrases for conversational mode
  static const List<String> acknowledgmentPhrases = [
    'Interesting...',
    'Good point!',
    'I see...',
    'Alright...',
    'Nice answer!',
    'Got it...',
    'Okay, let me ask you this...',
    'That makes sense...',
  ];

  /// Get a random acknowledgment phrase
  String getRandomAcknowledgment() {
    final random = DateTime.now().millisecondsSinceEpoch % acknowledgmentPhrases.length;
    return acknowledgmentPhrases[random];
  }

  /// Speak an acknowledgment with callback when done
  Future<void> speakAcknowledgment({Function()? onComplete}) async {
    final phrase = getRandomAcknowledgment();
    await speak(phrase);
    
    // Wait for speech to complete, then trigger callback
    if (onComplete != null) {
      // Use a listener for completion
      void completionHandler() {
        if (!_isSpeaking) {
          onComplete();
        }
      }
      
      // Store original callback and add our wrapper
      final originalCallback = onSpeakingChanged;
      onSpeakingChanged = (speaking) {
        originalCallback?.call(speaking);
        if (!speaking) {
          onSpeakingChanged = originalCallback; // Restore
          onComplete();
        }
      };
    }
  }


  /// Initialize voice services
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize TTS
      await _initTts();
      
      // Initialize STT
      await _initStt();

      _isInitialized = true;
      debugPrint('[VoiceService] Mobile initialized - TTS: $_isTtsReady, STT: $_isSttReady');
    } catch (e) {
      debugPrint('[VoiceService] Initialization error: $e');
      onError?.call('Voice services initialization failed');
    }
  }

  Future<void> _initTts() async {
    try {
      // Set up TTS
      await _flutterTts.setLanguage(_currentLocale);
      await _flutterTts.setSpeechRate(0.45); // Slower for clarity
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // Try to get voices and set a female one
      final voices = await _flutterTts.getVoices;
      if (voices != null && voices is List) {
        // Look for female English voice
        final femaleVoice = voices.firstWhere(
          (v) {
            final name = v['name']?.toString().toLowerCase() ?? '';
            final locale = v['locale']?.toString().toLowerCase() ?? '';
            return locale.contains('en') && 
                   (name.contains('female') || name.contains('zira') || 
                    name.contains('aditi') || name.contains('samantha'));
          },
          orElse: () => null,
        );
        
        if (femaleVoice != null) {
          await _flutterTts.setVoice({
            'name': femaleVoice['name'],
            'locale': femaleVoice['locale'],
          });
          debugPrint('[VoiceService] Set voice: ${femaleVoice['name']}');
        }
      }

      // Set up handlers
      _flutterTts.setStartHandler(() {
        _isSpeaking = true;
        onSpeakingChanged?.call(true);
      });

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        onSpeakingChanged?.call(false);
      });

      _flutterTts.setCancelHandler(() {
        _isSpeaking = false;
        onSpeakingChanged?.call(false);
      });

      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        onSpeakingChanged?.call(false);
        debugPrint('[VoiceService] TTS Error: $msg');
      });

      _isTtsReady = true;
      debugPrint('[VoiceService] TTS initialized successfully');
    } catch (e) {
      debugPrint('[VoiceService] TTS initialization error: $e');
      _isTtsReady = false;
    }
  }

  Future<void> _initStt() async {
    try {
      _isSttReady = await _speechToText.initialize(
        onError: (error) {
          debugPrint('[VoiceService] STT Error: ${error.errorMsg}');
          _isListening = false;
          onListeningChanged?.call(false);
        },
        onStatus: (status) {
          debugPrint('[VoiceService] STT Status: $status');
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            onListeningChanged?.call(false);
          }
        },
      );

      if (_isSttReady) {
        debugPrint('[VoiceService] STT initialized successfully');
      } else {
        debugPrint('[VoiceService] STT not available');
      }
    } catch (e) {
      debugPrint('[VoiceService] STT initialization error: $e');
      _isSttReady = false;
    }
  }

  /// Speak the given text
  Future<void> speak(String text) async {
    if (!_isTtsReady) {
      await _initTts();
    }

    if (_isSpeaking) {
      await stop();
    }

    if (text.trim().isEmpty) return;

    try {
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('[VoiceService] Speak error: $e');
      onError?.call('Failed to speak text');
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      _isSpeaking = false;
      onSpeakingChanged?.call(false);
    } catch (e) {
      debugPrint('[VoiceService] Stop error: $e');
    }
  }

  /// Start listening for speech
  Future<void> startListening({
    Function(String)? onResult,
  }) async {
    if (!_isSttReady) {
      await _initStt();
      if (!_isSttReady) {
        onError?.call('Speech recognition not available');
        return;
      }
    }

    // Stop TTS if speaking
    if (_isSpeaking) {
      await stop();
    }

    try {
      _isListening = true;
      onListeningChanged?.call(true);

      await _speechToText.listen(
        onResult: (SpeechRecognitionResult result) {
          final text = result.recognizedWords;
          if (text.isNotEmpty) {
            debugPrint('[VoiceService] Recognized: $text (final: ${result.finalResult})');
            onResult?.call(text);
            onTranscriptionResult?.call(text);
          }
          
          if (result.finalResult) {
            _isListening = false;
            onListeningChanged?.call(false);
          }
        },
        listenFor: const Duration(minutes: 30), // Effectively unlimited - stops on tap or silence
        pauseFor: const Duration(seconds: 4), // Stops after 4s of silence
        localeId: _currentLocale,
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      );
    } catch (e) {
      debugPrint('[VoiceService] Listen error: $e');
      _isListening = false;
      onListeningChanged?.call(false);
      onError?.call('Failed to start listening');
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    try {
      await _speechToText.stop();
      _isListening = false;
      onListeningChanged?.call(false);
    } catch (e) {
      debugPrint('[VoiceService] Stop listening error: $e');
    }
  }

  /// Change the voice locale
  Future<void> setLocale(String localeId) async {
    if (!availableLocales.containsKey(localeId)) return;
    
    _currentLocale = localeId;
    
    if (_isTtsReady) {
      await _flutterTts.setLanguage(localeId);
    }
  }

  /// Check if STT is available
  bool get isSttAvailable => _isSttReady;

  /// Check if TTS is available
  bool get isTtsAvailable => _isTtsReady;

  /// Dispose resources
  void dispose() {
    _flutterTts.stop();
    _speechToText.stop();
    _isInitialized = false;
  }
}
