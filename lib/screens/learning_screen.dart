import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/services/audio_service.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/widgets/audio_play_button.dart';
import 'package:children_english_learner/widgets/recording_button.dart';
import 'package:children_english_learner/widgets/assessment_result_card.dart';
import 'package:children_english_learner/widgets/learning_progress_indicator.dart';

/// 句子学习界面
///
/// 完整的学习流程：播放标准发音 → 录制用户发音 → 评估发音 → 显示结果
class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key});

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen>
    with WidgetsBindingObserver {
  late AudioService _audioService;
  late SpeechAssessmentService _assessmentService;

  bool _isPlaying = false;
  bool _isRecording = false;
  Duration _recordingTime = Duration.zero;
  Timer? _recordingTimer;
  String? _recordingError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initServices();
    _loadSentencesAfterFrame();
  }

  Future<void> _initServices() async {
    _audioService = AudioService();
    _assessmentService =
        AssessmentServiceFactory.createService(ApiProvider.azure);
    await _audioService.initialization;
  }

  void _loadSentencesAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      final selectedCategory = appProvider.selectedCategoryId;
      if (selectedCategory != null) {
        appProvider.loadSentencesByCategory(selectedCategory);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _stopPlayback();
      _stopRecordingIfActive();
    }
  }

  Future<void> _stopPlayback() async {
    if (_isPlaying) {
      await _audioService.stopPlayback();
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    }
  }

  Future<void> _stopRecordingIfActive() async {
    if (_isRecording) {
      _recordingTimer?.cancel();
      await _audioService.stopRecording();
      if (mounted) {
        setState(() {
          _isRecording = false;
          _recordingTime = Duration.zero;
        });
      }
    }
  }

  Future<void> _playCurrentSentence() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final sentence = appProvider.currentSentence;
    if (sentence == null) return;

    setState(() {
      _isPlaying = true;
      _recordingError = null;
    });

    try {
      if (sentence.audioPath.startsWith('http')) {
        await _audioService.playSentenceFromUrl(sentence.audioPath);
      } else {
        await _audioService.playSentence(sentence.audioPath);
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('播放失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    }
  }

  Future<void> _requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      setState(() {
        _recordingError = '需要麦克风权限才能录音，请在设置中开启';
      });
    }
  }

  void _startRecordingTimer() {
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordingTime = Duration(seconds: timer.tick);
      });
    });
  }

  Future<void> _startRecording() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final sentence = appProvider.currentSentence;
    if (sentence == null) return;

    // 检查权限
    final hasPermission = await Permission.microphone.isGranted;
    if (!hasPermission) {
      await _requestMicrophonePermission();
      final newStatus = await Permission.microphone.isGranted;
      if (!newStatus) return;
    }

    setState(() {
      _isRecording = true;
      _recordingTime = Duration.zero;
      _recordingError = null;
    });

    _startRecordingTimer();

    try {
      // 最长录音 30 秒
      final recording = await _audioService.recordUserSpeech(
        maxDurationSeconds: 30,
      );

      if (mounted) {
        // 录音完成，开始评估
        await _assessRecording(recording.filePath, sentence.text);
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _recordingError = '录音失败: $e';
          _isRecording = false;
        });
      }
    } finally {
      _recordingTimer?.cancel();
    }
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    await _audioService.stopRecording();
    // The recording future will complete and handle assessment
    setState(() {
      _isRecording = false;
    });
  }

  Future<void> _assessRecording(String audioPath, String referenceText) async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    appProvider.setLearningStatus(LearningStatus.assessing);

    try {
      // 转换音频格式并评估
      final convertedPath = await _audioService.convertToApiFormat(audioPath);
      final result = await _assessmentService.assessPronunciation(
        referenceText: referenceText,
        audioFilePath: convertedPath,
      );

      appProvider.setAssessmentResult(result);
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('评估失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
        appProvider.setLearningStatus(LearningStatus.initial);
      }
    } finally {
      // 清理临时文件
      await _audioService.cleanupTempFiles();
    }
  }

  void _retryAssessment() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    appProvider.resetAssessment();
    setState(() {
      _recordingError = null;
      _recordingTime = Duration.zero;
    });
  }

  void _goToPrevious() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    _stopPlayback();
    _stopRecordingIfActive();
    appProvider.previousSentence();
    setState(() {
      _recordingError = null;
      _recordingTime = Duration.zero;
    });
  }

  void _goToNext() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    _stopPlayback();
    _stopRecordingIfActive();
    appProvider.nextSentence();
    setState(() {
      _recordingError = null;
      _recordingTime = Duration.zero;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordingTimer?.cancel();
    _audioService.dispose();
    _assessmentService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final sentence = appProvider.currentSentence;
    final learningStatus = appProvider.learningStatus;
    final assessmentResult = appProvider.lastAssessmentResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('句子练习'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回分类选择',
          onPressed: () => context.go(AppRoutes.home),
        ),
        actions: [
          if (appProvider.hasPrevious)
            IconButton(
              icon: const Icon(Icons.skip_previous),
              tooltip: '上一句',
              onPressed: _goToPrevious,
            ),
          if (appProvider.hasNext)
            IconButton(
              icon: const Icon(Icons.skip_next),
              tooltip: '下一句',
              onPressed: _goToNext,
            ),
        ],
      ),
      body: appProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : sentence == null
              ? const Center(child: Text('没有找到句子'))
              : _buildContent(context, appProvider, sentence, learningStatus,
                  assessmentResult),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppProvider appProvider,
    Sentence sentence,
    LearningStatus learningStatus,
    AssessmentResult? assessmentResult,
  ) {
    final canRecord = !_isPlaying && !_isRecording && learningStatus != LearningStatus.assessing;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LearningProgressIndicator(
            currentIndex: appProvider.currentSentenceIndex,
            total: appProvider.totalSentences,
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Text(
              sentence.text,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                height: 1.5,
                color: Colors.green,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: AudioPlayButton(
              onPressed: _playCurrentSentence,
              isPlaying: _isPlaying,
              isLoading: learningStatus == LearningStatus.assessing,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: RecordingButton(
              onPressed: _isRecording ? _stopRecording : _startRecording,
              isRecording: _isRecording,
              isEnabled: canRecord,
              errorMessage: _recordingError,
              recordingTime: _recordingTime,
            ),
          ),
          const SizedBox(height: 24),
          if (learningStatus == LearningStatus.assessing) ...[
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('正在评估发音...'),
                ],
              ),
            ),
          ] else if (assessmentResult != null) ...[
            AssessmentResultCard(
              result: assessmentResult,
              onRetry: _retryAssessment,
            ),
            const SizedBox(height: 24),
            if (appProvider.hasNext)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _goToNext,
                child: const Text(
                  '下一句',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
