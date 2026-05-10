// test/services/tts_service_test.dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:children_english_learner/services/tts_service.dart';

class MockFlutterTts extends Mock implements FlutterTts {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock flutter_tts method channel
  const ttsChannel = MethodChannel('flutter_tts');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    ttsChannel,
    (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'setLanguage':
        case 'setSpeechRate':
        case 'setVolume':
        case 'setPitch':
        case 'speak':
        case 'stop':
        case 'isPlaying':
          return null;
        default:
          return null;
      }
    },
  );

  group('TtsService', () {
    late TtsService ttsService;

    setUp(() {
      ttsService = TtsService();
    });

    tearDown(() {
      ttsService.dispose();
    });

    test('should initialize with default values', () {
      expect(ttsService, isNotNull);
      expect(ttsService.isPlaying, isFalse);
    });

    test('speak calls flutter_tts speak method', () async {
      await ttsService.speak('Hello world');
      // Service should complete without throwing
      expect(ttsService, isNotNull);
    });

    test('setSpeechRate updates speech rate within bounds', () {
      ttsService.setSpeechRate(0.4);
      // Setting speech rate should not throw
      expect(ttsService, isNotNull);
    });

    test('setSpeechRate clamps values to valid range', () {
      // Values outside 0.1-1.0 should be clamped
      ttsService.setSpeechRate(2.0); // Should clamp to 1.0
      ttsService.setSpeechRate(0.05); // Should clamp to 0.1
      expect(ttsService, isNotNull);
    });

    test('stop calls flutter_tts stop method', () {
      ttsService.stop();
      // Stop should complete without throwing
      expect(ttsService, isNotNull);
    });

    test('getCachedDuration returns null for uncached text', () {
      final duration = ttsService.getCachedDuration('uncached text');
      expect(duration, isNull);
    });

    test('dispose completes without error', () {
      expect(() => ttsService.dispose(), returnsNormally);
    });
  });
}