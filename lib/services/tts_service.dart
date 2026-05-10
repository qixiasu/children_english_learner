// lib/services/tts_service.dart
import 'package:flutter_tts/flutter_tts.dart';

/// TtsService encapsulates the flutter_tts package to provide
/// text-to-speech functionality with child-friendly settings.
class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  bool _isPlaying = false;
  double _speechRate = 0.4; // Child-friendly speech rate

  // In-memory cache for durations of already-spoken sentences
  final Map<String, Duration> _durationCache = {};

  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(_speechRate);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    _isInitialized = true;
  }

  /// Speaks the given text aloud.
  Future<void> speak(String text) async {
    await _ensureInitialized();
    await _flutterTts.speak(text);
  }

  /// Stops any ongoing speech playback.
  void stop() {
    _flutterTts.stop();
    _isPlaying = false;
  }

  /// Sets the speech rate (0.1 to 1.0, child-friendly default is 0.4).
  void setSpeechRate(double rate) {
    _speechRate = rate.clamp(0.1, 1.0);
    _flutterTts.setSpeechRate(_speechRate);
  }

  /// Returns true if TTS is currently playing.
  bool get isPlaying => _isPlaying;

  /// Returns cached duration for a given text, or null if not cached.
  Duration? getCachedDuration(String text) => _durationCache[text];

  /// Caches the duration for a given text.
  void cacheDuration(String text, Duration duration) {
    _durationCache[text] = duration;
  }

  /// Disposes of the TTS service resources.
  void dispose() {
    _flutterTts.stop();
  }
}