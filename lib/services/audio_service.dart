// lib/services/audio_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:children_english_learner/utils/audio_converter.dart';
import 'package:children_english_learner/utils/constants.dart';

class AudioRecording {
  final String filePath;
  final Duration duration;
  final int sampleRate;
  final int channels;

  AudioRecording({
    required this.filePath,
    required this.duration,
    required this.sampleRate,
    required this.channels,
  });
}

class AudioService {
  final AudioPlayer _player = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();
  final List<String> _tempFilePaths = [];
  bool _isRecording = false;

  final Future<void> initialization;
  AudioService() : initialization = _initAudioSession();

  static Future<void> _initAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
      avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.allowBluetooth |
          AVAudioSessionCategoryOptions.defaultToSpeaker,
      avAudioSessionMode: AVAudioSessionMode.defaultMode,
      avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
      avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
      androidAudioAttributes: const AndroidAudioAttributes(
        contentType: AndroidAudioContentType.speech,
        usage: AndroidAudioUsage.voiceCommunication,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
      androidWillPauseWhenDucked: true,
    ));
  }

  // 播放句子音频
  Future<void> playSentence(String audioPath) async {
    try {
      await _player.stop();
      // Check if it's an asset path or a file path
      if (audioPath.startsWith('assets/')) {
        // It's a local asset
        await _player.setAsset(audioPath);
      } else {
        // It's a file path (recording)
        await _player.setFilePath(audioPath);
      }
      await _player.play();
      // 等待播放完成
      await _player.playerStateStream.firstWhere((state) => !state.playing);
    } on Exception catch (e) {
      debugPrint('Error playing audio: $e');
      rethrow;
    }
  }

  Future<void> playSentenceFromUrl(String audioUrl) async {
    try {
      await _player.stop();
      await _player.setUrl(audioUrl);
      await _player.play();
      // 等待播放完成
      await _player.playerStateStream.firstWhere((state) => !state.playing);
    } on Exception catch (e) {
      debugPrint('Error playing audio from URL: $e');
      rethrow;
    }
  }

  Future<void> stopPlayback() async {
    await _player.stop();
  }

  // 录音功能
  Future<AudioRecording> recordUserSpeech({
    required int maxDurationSeconds,
    bool enableNoiseReduction = true,
  }) async {
    try {
      // Check microphone permission
      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission denied');
      }

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final tempPath = '${tempDir.path}/recording_$timestamp.wav';
      _tempFilePaths.add(tempPath);
      _isRecording = true;

      // 配置录音参数 - record package uses RecordConfig
      const config = RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: AppConstants.audioSampleRate,
        numChannels: AppConstants.audioChannels,
        bitRate: 16000,
      );

      // 开始录音
      await _recorder.start(config, path: tempPath);

      // 等待指定时长
      await Future.delayed(Duration(seconds: maxDurationSeconds));

      // 停止录音
      await _recorder.stop();
      _isRecording = false;

      // 获取录音信息
      final file = File(tempPath);
      final exists = await file.exists();
      if (!exists) {
        throw Exception('Recording file not created');
      }

      final fileSize = await file.length();
      final duration = Duration(milliseconds: (fileSize / (AppConstants.audioSampleRate * 2)).floor() * 1000);

      String finalFilePath = tempPath;

      // Apply noise reduction if enabled
      if (enableNoiseReduction) {
        finalFilePath = await AudioConverter.applyNoiseReduction(tempPath);
        _tempFilePaths.add(finalFilePath);
      }

      return AudioRecording(
        filePath: finalFilePath,
        duration: duration,
        sampleRate: AppConstants.audioSampleRate,
        channels: AppConstants.audioChannels,
      );
    } on Exception catch (e) {
      debugPrint('Error recording audio: $e');
      rethrow;
    }
  }

  Future<void> stopRecording() async {
    if (_isRecording) {
      await _recorder.stop();
      _isRecording = false;
    }
  }

  // Check if currently recording
  bool get isRecording => _isRecording;

  // 音频格式转换
  Future<String> convertToApiFormat(String sourcePath) async {
    final convertedPath = await AudioConverter.convertToWav(
      sourcePath,
      sampleRate: AppConstants.audioSampleRate,
      channels: AppConstants.audioChannels,
    );
    _tempFilePaths.add(convertedPath);
    return convertedPath;
  }

  // 清理临时文件
  Future<void> cleanupTempFiles() async {
    for (final path in _tempFilePaths) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _tempFilePaths.clear();
  }

  Future<void> dispose() async {
    await cleanupTempFiles();
    await _player.dispose();
    await _recorder.dispose();
  }
}
