import 'package:flutter/foundation.dart';

// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// Voice service for TTS and STT functionality using Web Speech API
class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  bool _isInitialized = false;

  // State
  bool _isSpeaking = false;
  bool _isListening = false;
  String _currentLocale = 'en-IN'; // Indian English default

  // Web Speech objects
  dynamic _speechSynthesis;
  dynamic _speechRecognition;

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
    
    if (onComplete != null) {
      final originalCallback = onSpeakingChanged;
      onSpeakingChanged = (speaking) {
        originalCallback?.call(speaking);
        if (!speaking) {
          onSpeakingChanged = originalCallback;
          onComplete();
        }
      };
    }
  }


  /// Initialize voice services
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      if (kIsWeb) {
        // Initialize Web Speech API
        _speechSynthesis = html.window.speechSynthesis;
        
        // Check if SpeechRecognition is available
        try {
          _speechRecognition = js.context.callMethod('eval', [
            '''(function() {
              var SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
              if (SpeechRecognition) {
                return new SpeechRecognition();
              }
              return null;
            })()'''
          ]);
        } catch (e) {
          debugPrint('[VoiceService] SpeechRecognition not available: $e');
        }
      }

      _isInitialized = true;
      debugPrint('[VoiceService] Initialized successfully');
    } catch (e) {
      debugPrint('[VoiceService] Initialization error: $e');
      onError?.call('Voice services initialization failed');
    }
  }

  /// Speak the given text using Web Speech API
  Future<void> speak(String text) async {
    if (!kIsWeb) return;
    if (text.trim().isEmpty) return;

    try {
      // Stop any current speech
      await stop();

      // Create utterance
      final utterance = html.SpeechSynthesisUtterance(text);
      utterance.lang = _currentLocale;
      utterance.rate = 0.85; // Slightly slower for clarity
      utterance.pitch = 1.0;
      utterance.volume = 1.0;

      // Try to find a female voice
      final voices = _speechSynthesis?.getVoices() as List<dynamic>?;
      if (voices != null && voices.isNotEmpty) {
        // Look for Indian English female voice first
        var selectedVoice = voices.where((v) {
          final name = (v.name as String?)?.toLowerCase() ?? '';
          final lang = (v.lang as String?)?.toLowerCase() ?? '';
          return lang.contains('en-in') && 
                 (name.contains('female') || name.contains('zira') || name.contains('aditi'));
        }).firstOrNull;

        // Fallback to any English female voice
        selectedVoice ??= voices.where((v) {
          final name = (v.name as String?)?.toLowerCase() ?? '';
          final lang = (v.lang as String?)?.toLowerCase() ?? '';
          return lang.startsWith('en') && 
                 (name.contains('female') || name.contains('zira') || name.contains('samantha'));
        }).firstOrNull;

        // Fallback to first English voice
        selectedVoice ??= voices.where((v) {
          final lang = (v.lang as String?)?.toLowerCase() ?? '';
          return lang.startsWith('en');
        }).firstOrNull;

        if (selectedVoice != null) {
          utterance.voice = selectedVoice;
        }
      }

      // Set up event handlers
      utterance.onStart.listen((_) {
        _isSpeaking = true;
        onSpeakingChanged?.call(true);
      });

      utterance.onEnd.listen((_) {
        _isSpeaking = false;
        onSpeakingChanged?.call(false);
      });

      utterance.onError.listen((event) {
        _isSpeaking = false;
        onSpeakingChanged?.call(false);
        debugPrint('[VoiceService] TTS Error: $event');
      });

      // Speak
      _speechSynthesis?.speak(utterance);
      
    } catch (e) {
      debugPrint('[VoiceService] Speak error: $e');
      onError?.call('Failed to speak text');
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    if (!kIsWeb) return;

    try {
      _speechSynthesis?.cancel();
      _isSpeaking = false;
      onSpeakingChanged?.call(false);
    } catch (e) {
      debugPrint('[VoiceService] Stop error: $e');
    }
  }

  /// Start listening for speech using Web Speech API
  Future<void> startListening({
    Function(String)? onResult,
  }) async {
    if (!kIsWeb) {
      onError?.call('Voice input not supported on this platform');
      return;
    }

    try {
      // Create new recognition instance each time
      final recognition = js.context.callMethod('eval', [
        '''(function() {
          var SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
          if (SpeechRecognition) {
            var rec = new SpeechRecognition();
            rec.continuous = true;
            rec.interimResults = true;
            rec.lang = '$_currentLocale';
            return rec;
          }
          return null;
        })()'''
      ]);

      if (recognition == null) {
        onError?.call('Speech recognition not available in this browser');
        return;
      }

      // Stop TTS if speaking
      if (_isSpeaking) {
        await stop();
      }

      _isListening = true;
      onListeningChanged?.call(true);

      // Set up result handler using JS interop
      js.context['_voiceResultCallback'] = (dynamic event) {
        try {
          final results = event['results'];
          if (results != null) {
            String transcript = '';
            final resultsLength = results['length'] as int;
            for (int i = 0; i < resultsLength; i++) {
              final result = results[i];
              if (result != null) {
                final alternative = result[0];
                if (alternative != null) {
                  transcript += alternative['transcript'].toString();
                }
              }
            }
            if (transcript.isNotEmpty) {
              onResult?.call(transcript);
              onTranscriptionResult?.call(transcript);
            }
          }
        } catch (e) {
          debugPrint('[VoiceService] Result parsing error: $e');
        }
      };

      js.context['_voiceEndCallback'] = () {
        _isListening = false;
        onListeningChanged?.call(false);
      };

      js.context['_voiceErrorCallback'] = (dynamic event) {
        _isListening = false;
        onListeningChanged?.call(false);
        final error = event['error']?.toString() ?? 'Unknown error';
        debugPrint('[VoiceService] STT Error: $error');
        if (error != 'aborted') {
          onError?.call('Speech recognition error: $error');
        }
      };

      // Attach handlers and start
      js.context.callMethod('eval', [
        '''(function(rec) {
          rec.onresult = function(e) { _voiceResultCallback(e); };
          rec.onend = function() { _voiceEndCallback(); };
          rec.onerror = function(e) { _voiceErrorCallback(e); };
          rec.start();
        })'''
      ]).call([recognition]);

      _speechRecognition = recognition;

    } catch (e) {
      debugPrint('[VoiceService] Listen error: $e');
      _isListening = false;
      onListeningChanged?.call(false);
      onError?.call('Failed to start listening');
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    if (!kIsWeb) return;

    try {
      if (_speechRecognition != null) {
        js.context.callMethod('eval', [
          '''(function(rec) { if (rec && rec.stop) rec.stop(); })'''
        ]).call([_speechRecognition]);
      }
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
  }

  /// Check if STT is available
  bool get isSttAvailable => kIsWeb;

  /// Check if TTS is available
  bool get isTtsAvailable => kIsWeb;

  /// Dispose resources
  void dispose() {
    stop();
    stopListening();
    _isInitialized = false;
  }
}
