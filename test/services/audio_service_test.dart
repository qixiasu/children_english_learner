// test/services/audio_service_test.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/audio_service.dart';
import 'package:children_english_learner/utils/audio_converter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock path_provider method channel
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    pathChannel,
    (MethodCall methodCall) async {
      if (methodCall.method == 'getTemporaryDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    },
  );

  // Mock record plugin method channels
  const recordChannel = MethodChannel('com.llfbandit.record/messages');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    recordChannel,
    (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'create':
          return null;
        case 'dispose':
          return null;
        case 'start':
          return null;
        case 'stop':
          return null;
        case 'pause':
          return null;
        case 'resume':
          return null;
        case 'isRecording':
          return false;
        case 'isPaused':
          return false;
        case 'hasPermission':
          return true;
        default:
          return null;
      }
    },
  );

  // Mock just_audio plugin method channels
  const audioChannel = MethodChannel('com.ryanheise.just_audio');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    audioChannel,
    (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'create':
          return null;
        case 'dispose':
          return null;
        case 'stop':
          return null;
        case 'play':
          return null;
        case 'pause':
          return null;
        case 'setVolume':
          return null;
        case 'setAsset':
          return null;
        case 'setUrl':
          return null;
        case 'setAudioSource':
          return null;
        default:
          return null;
      }
    },
  );

  // Mock audio_player method channel (alternative name)
  const audioPlayerChannel = MethodChannel('com.ryanheise.audio_player');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    audioPlayerChannel,
    (MethodCall methodCall) async {
      return null;
    },
  );

  group('AudioService', () {
    late AudioService audioService;

    setUp(() {
      audioService = AudioService();
    });

    tearDown(() async {
      await audioService.dispose();
    });

    test('should initialize correctly', () async {
      expect(audioService, isNotNull);
      expect(audioService.isRecording, isFalse);
    });

    test('isRecording returns false initially', () {
      expect(audioService.isRecording, isFalse);
    });

    test('stopPlayback completes without error', () async {
      await expectLater(audioService.stopPlayback(), completes);
    });

    test('convertToApiFormat returns source path unchanged', () async {
      const testPath = 'test/audio.wav';
      final result = await audioService.convertToApiFormat(testPath);
      expect(result, equals(testPath));
    });

    test('cleanupTempFiles handles empty list', () async {
      await expectLater(audioService.cleanupTempFiles(), completes);
    });

    test('dispose completes without error', () async {
      await expectLater(audioService.dispose(), completes);
    });
  });

  group('AudioConverter', () {
    test('should convert raw audio to WAV format', () async {
      const testPath = 'test_audio.raw';
      // Create test file with 1000 bytes of sample data
      final testFile = File(testPath);
      await testFile.writeAsBytes(List.generate(1000, (i) => i % 256));

      try {
        final convertedPath = await AudioConverter.convertToWav(
          testPath,
          sampleRate: 16000,
          channels: 1,
        );

        expect(convertedPath, isNotEmpty);
        expect(convertedPath.endsWith('.wav'), isTrue);

        final convertedFile = File(convertedPath);
        expect(await convertedFile.exists(), isTrue);

        // WAV file should be 44 bytes (header) + 1000 bytes data = 1044 bytes
        final fileSize = await convertedFile.length();
        expect(fileSize, equals(1044));

        // Clean up
        if (await convertedFile.exists()) {
          await convertedFile.delete();
        }
      } finally {
        if (await testFile.exists()) {
          await testFile.delete();
        }
      }
    });

    test('should throw exception when source file does not exist', () async {
      expect(
        () => AudioConverter.convertToWav(
          'non_existent_file.raw',
          sampleRate: 16000,
          channels: 1,
        ),
        throwsException,
      );
    });

    test('should apply noise reduction to audio', () async {
      // Create a simple test audio file with some low amplitude samples
      final tempDir = Directory.systemTemp;
      final testPath = '${tempDir.path}/test_noise_audio.wav';
      final testFile = File(testPath);

      // Create 200 samples with some below-threshold values
      final bytes = Uint8List(400);
      for (var i = 0; i < 200; i++) {
        final value = i * 10; // Varies from 0 to 1990
        bytes[i * 2] = value & 0xFF;
        bytes[i * 2 + 1] = (value >> 8) & 0xFF;
      }
      await testFile.writeAsBytes(bytes);

      try {
        final processedPath = await AudioConverter.applyNoiseReduction(testPath);
        expect(processedPath, isNotEmpty);
        expect(await File(processedPath).exists(), isTrue);

        // Clean up
        if (await File(processedPath).exists()) {
          await File(processedPath).delete();
        }
      } finally {
        if (await testFile.exists()) {
          await testFile.delete();
        }
      }
    });
  });
}
