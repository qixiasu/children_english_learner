// lib/services/audio_service.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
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
  String? _currentRecordingPath;
  Completer<AudioRecording?>? _recordingCompleter;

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
  Future<void> playSentence(String audioPath, {double volume = 1.0}) async {
    final completer = Completer<void>();
    StreamSubscription<PlayerState>? subscription;

    try {
      await _player.stop();
      await _player.setVolume(volume);
      // Check if it's an asset path or a file path
      if (audioPath.startsWith('assets/')) {
        // It's a local asset
        await _player.setAsset(audioPath);
      } else {
        // It's a file path (recording)
        final file = File(audioPath);
        if (await file.exists()) {
          final fileSize = await file.length();
          debugPrint('播放录音文件: $audioPath, 大小: $fileSize 字节');

          // 对于 Windows 上的 WAV 文件，使用 file:// URI 格式
          // 需要确保路径格式正确：/C:/path/to/file.wav 或 file:///C:/path/to/file.wav
          var uriPath = audioPath.replaceAll('\\', '/');
          if (!uriPath.startsWith('/')) {
            uriPath = '/$uriPath';
          }
          final uri = Uri(scheme: 'file', path: uriPath);
          debugPrint('播放 URI: $uri');

          await _player.setAudioSource(AudioSource.uri(uri));
        } else {
          throw Exception('音频文件不存在: $audioPath');
        }
      }

      // 在播放之前就开始监听状态变化，避免错过 completed 事件
      // 只在 processingState == completed 时完成，不要检查 !state.playing
      // 因为初始状态 playing 就是 false，会导致 Future 立即完成
      subscription = _player.playerStateStream.listen(
        (state) {
          if (state.processingState == ProcessingState.completed) {
            if (!completer.isCompleted) {
              completer.complete();
            }
          }
        },
        onError: (Object error) {
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
      );

      await _player.play();
      await completer.future;
    } on Exception catch (e) {
      debugPrint('播放音频错误: $e');
      if (!completer.isCompleted) {
        rethrow;
      }
    } finally {
      await subscription?.cancel();
    }
  }

  Future<void> playSentenceFromUrl(String audioUrl, {double volume = 1.0}) async {
    final completer = Completer<void>();
    StreamSubscription<PlayerState>? subscription;

    try {
      await _player.stop();
      await _player.setVolume(volume);
      await _player.setUrl(audioUrl);

      // 在播放之前就开始监听状态变化，避免错过 completed 事件
      // 只在 processingState == completed 时完成，不要检查 !state.playing
      // 因为初始状态 playing 就是 false，会导致 Future 立即完成
      subscription = _player.playerStateStream.listen(
        (state) {
          if (state.processingState == ProcessingState.completed) {
            if (!completer.isCompleted) {
              completer.complete();
            }
          }
        },
        onError: (Object error) {
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
      );

      await _player.play();
      await completer.future;
    } on Exception catch (e) {
      debugPrint('Error playing audio from URL: $e');
      if (!completer.isCompleted) {
        rethrow;
      }
    } finally {
      await subscription?.cancel();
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
        throw Exception('麦克风权限被拒绝');
      }

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      // Windows 平台使用 WAV 格式（record 包在 Windows 上原生支持）
      final tempPath = '${tempDir.path}/recording_$timestamp.wav';
      _tempFilePaths.add(tempPath);
      _currentRecordingPath = tempPath;
      _isRecording = true;

      // 配置录音参数 - Windows 上使用 WAV 格式
      const config = RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000, // 降低采样率提高兼容性
        numChannels: 1,    // 单声道提高兼容性
        bitRate: 16000,
      );

      // 开始录音
      await _recorder.start(config, path: tempPath);

      // 创建 Completer 来处理录音完成
      _recordingCompleter = Completer<AudioRecording?>();

      // 设置最大时长计时器
      final maxDurationTimer = Timer(Duration(seconds: maxDurationSeconds), () {
        if (_isRecording) {
          _finishRecording(enableNoiseReduction: enableNoiseReduction);
        }
      });

      // 等待录音完成（手动停止或超时）
      final result = await _recordingCompleter!.future;
      maxDurationTimer.cancel();

      if (result == null) {
        throw Exception('录音被取消');
      }

      return result;
    } on Exception catch (e) {
      debugPrint('录音错误: $e');
      _isRecording = false;
      _currentRecordingPath = null;
      _recordingCompleter = null;
      rethrow;
    }
  }

  // 完成录音并处理结果
  Future<void> _finishRecording({bool enableNoiseReduction = true}) async {
    if (!_isRecording || _currentRecordingPath == null) {
      _recordingCompleter?.complete(null);
      return;
    }

    try {
      // 停止录音
      final String? path = await _recorder.stop();
      _isRecording = false;

      if (path == null) {
        _recordingCompleter?.completeError(Exception('录音文件未创建'));
        return;
      }

      // 等待文件写入完成
      await Future.delayed(const Duration(milliseconds: 500));

      // 获取录音信息
      final file = File(path);
      final exists = await file.exists();
      if (!exists) {
        _recordingCompleter?.completeError(Exception('录音文件不存在: $path'));
        return;
      }

      final fileSize = await file.length();
      if (fileSize < 100) {
        _recordingCompleter?.completeError(Exception('录音时间太短'));
        return;
      }

      // 读取文件头验证 WAV 格式
      final headerBytes = await file.openRead(0, 12).first;
      final isWav = _isValidWavHeader(headerBytes);
      debugPrint('录音文件格式验证: ${isWav ? "有效 WAV" : "未知格式"}');
      debugPrint('录音文件已保存: $path, 大小: $fileSize 字节');

      // WAV 格式时长计算：文件大小 / (采样率 * 声道数 * 2字节/样本)
      final duration = Duration(milliseconds: (fileSize / (16000 * 1 * 2) * 1000).floor());

      // 直接使用原始文件 - record 包在 Windows 上生成的 WAV 应该可以直接播放
      final finalFilePath = path;

      final recording = AudioRecording(
        filePath: finalFilePath,
        duration: duration,
        sampleRate: AppConstants.audioSampleRate,
        channels: AppConstants.audioChannels,
      );

      _recordingCompleter?.complete(recording);
    } on Exception catch (e) {
      _recordingCompleter?.completeError(e);
    } finally {
      _currentRecordingPath = null;
      _recordingCompleter = null;
    }
  }

  Future<void> stopRecording() async {
    if (_isRecording) {
      await _finishRecording(enableNoiseReduction: true);
    }
  }

  // Check if currently recording
  bool get isRecording => _isRecording;

  // 音频格式转换 - 暂时禁用，直接返回原文件确保播放兼容性
  Future<String> convertToApiFormat(String sourcePath) async {
    // 注意：AAC 格式不需要转换，直接返回原文件
    // 如果评估服务需要特定格式，可以在这里添加转换逻辑
    return sourcePath;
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

  // 验证 WAV 文件头
  static bool _isValidWavHeader(List<int> bytes) {
    if (bytes.length < 12) return false;
    // 检查 RIFF + WAVE 标识
    final riff = String.fromCharCodes(bytes.sublist(0, 4));
    final wave = String.fromCharCodes(bytes.sublist(8, 12));
    return riff == 'RIFF' && wave == 'WAVE';
  }
}
