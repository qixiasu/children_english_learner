import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/services/audio_service.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/tts_service.dart';
import 'package:children_english_learner/services/translation_service.dart';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/models/sentence.dart';
import 'package:children_english_learner/utils/constants.dart';
import 'package:children_english_learner/widgets/audio_play_button.dart';
import 'package:children_english_learner/widgets/recording_button.dart';
import 'package:children_english_learner/widgets/assessment_result_card.dart';
import 'package:children_english_learner/widgets/learning_progress_indicator.dart';
import 'package:children_english_learner/widgets/star_earned_animation.dart';
import 'package:children_english_learner/theme/app_theme.dart';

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
  late TtsService _ttsService;
  late TranslationService _translationService;

  bool _isPlaying = false;
  bool _isRecording = false;
  bool _isPlayingRecording = false;
  Duration _recordingTime = Duration.zero;
  Timer? _recordingTimer;
  String? _recordingError;
  String? _lastRecordingPath;
  bool _showStarAnimation = false;
  int _lastAnimationScore = 0;
  bool _showTranslation = false;
  String? _currentTranslation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initServices();
    _loadSentencesAfterFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appProvider = Provider.of<AppProvider>(context);
    final result = appProvider.lastAssessmentResult;

    // 当评估结果从无变为有时，触发星星动画
    if (result != null && result.overallScore.toInt() != _lastAnimationScore) {
      _lastAnimationScore = result.overallScore.toInt();
      // 延迟一小段时间，让评估结果先显示
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() {
            _showStarAnimation = true;
          });
        }
      });
    }
  }

  Future<void> _initServices() async {
    _audioService = AudioService();
    // 根据设置选择评估服务
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final provider = _parseApiProvider(appProvider.settings.assessmentProvider);
    _assessmentService = AssessmentServiceFactory.createService(provider);
    await _audioService.initialization;
    // TTS 和翻译服务
    _ttsService = TtsService();
    _translationService = TranslationService(
      secretId: AppConstants.tencentSecretId,
      secretKey: AppConstants.tencentSecretKey,
    );
  }

  ApiProvider _parseApiProvider(String provider) {
    switch (provider) {
      case 'local':
        return ApiProvider.local;
      case 'tencent':
        return ApiProvider.tencent;
      case 'google':
        return ApiProvider.google;
      case 'iflytek':
        return ApiProvider.iflytek;
      default:
        return ApiProvider.tencent;
    }
  }

  void _loadSentencesAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      final selectedCategory = appProvider.selectedCategoryId;
      if (selectedCategory == null) return;

      await appProvider.loadSentencesByCategory(selectedCategory);
      await appProvider.restoreSessionPosition(selectedCategory);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _stopPlayback();
      _stopRecordingIfActive();
      final appProvider = Provider.of<AppProvider>(context, listen: false);
      unawaited(appProvider.saveSession());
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
      // 检查是否有本地音频
      final hasLocalAudio = sentence.audioPath.isNotEmpty &&
          !sentence.audioPath.startsWith('http');

      if (hasLocalAudio) {
        await _audioService.playSentence(sentence.audioPath,
            volume: appProvider.settings.volume);
      } else {
        // 使用 TTS 播放
        await _ttsService.speak(sentence.text);

        // 请求翻译
        try {
          final translation = await _translationService.translate(sentence.text);
          if (mounted) {
            setState(() {
              _currentTranslation = translation;
              _showTranslation = true;
            });
          }
        } catch (e) {
          debugPrint('翻译失败: $e');
        }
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
        // 录音完成，先保存录音路径（这样用户可以立即播放）
        setState(() {
          _lastRecordingPath = recording.filePath;
          _isRecording = false;
        });

        // 然后开始评估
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
    // 停止录音 - recordUserSpeech 的 Future 会自动完成并处理评估
    await _audioService.stopRecording();
  }

  Future<void> _playRecording() async {
    if (_lastRecordingPath == null) return;

    setState(() {
      _isPlayingRecording = true;
    });

    final appProvider = Provider.of<AppProvider>(context, listen: false);

    try {
      await _audioService.playSentence(_lastRecordingPath!,
          volume: appProvider.settings.volume);
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('播放录音失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlayingRecording = false;
        });
      }
    }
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
        additionalParams: {
          'recordingDuration': _recordingTime.inSeconds.toDouble(),
        },
      );

      await appProvider.setAssessmentResult(result);
    } on Exception catch (_) {
      // 云API失败，自动降级到本地评估
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('网络评估不可用，已切换到本地评估模式'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 3),
          ),
        );

        // 使用本地评估服务
        final localService = AssessmentServiceFactory.createService(ApiProvider.local);
        try {
          final localResult = await localService.assessPronunciation(
            referenceText: referenceText,
            audioFilePath: audioPath,
            additionalParams: {
              'recordingDuration': _recordingTime.inSeconds.toDouble(),
            },
          );
          await appProvider.setAssessmentResult(localResult);
        } finally {
          await localService.dispose();
        }
      }
    }
    // 注意：不在这里清理临时文件，因为用户还需要播放
    // 临时文件会在 dispose 时或切换句子时清理
  }

  void _retryAssessment() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    appProvider.resetAssessment();
    setState(() {
      _recordingError = null;
      _recordingTime = Duration.zero;
      _lastRecordingPath = null;
      _showStarAnimation = false;
      _lastAnimationScore = 0;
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
      _lastRecordingPath = null;
      _showStarAnimation = false;
      _lastAnimationScore = 0;
      _currentTranslation = null;
      _showTranslation = false;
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
      _lastRecordingPath = null;
      _showStarAnimation = false;
      _lastAnimationScore = 0;
      _currentTranslation = null;
      _showTranslation = false;
    });
  }

  void _navigateHomeAndClearSession() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    appProvider.clearSelection();
    context.go(AppRoutes.home);
  }

  void _showCompletionCelebration(AppProvider appProvider) {
    final category = appProvider.selectedCategoryId;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _LearningCompletedDialog(
        totalSentences: appProvider.totalSentences,
        onReturnHome: () {
          Navigator.pop(context);
          if (category != null) {
            unawaited(AppProvider.clearSession(category));
          }
          _navigateHomeAndClearSession();
        },
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordingTimer?.cancel();
    _audioService.dispose();
    _assessmentService.dispose();
    _ttsService.dispose();
    _translationService.dispose();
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
        title: Text(appProvider.isRandomLearningMode ? '自由练习' : '句子练习'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: _navigateHomeAndClearSession,
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showTranslation ? Icons.visibility : Icons.visibility_off,
            ),
            tooltip: _showTranslation ? '隐藏翻译' : '显示翻译',
            onPressed: () {
              setState(() {
                _showTranslation = !_showTranslation;
              });
            },
          ),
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
      body: Stack(
        children: [
          appProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : sentence == null
                  ? const Center(child: Text('没有找到句子'))
                  : _buildContent(context, appProvider, sentence, learningStatus,
                      assessmentResult),
          // 星星获得动画
          if (_showStarAnimation)
            StarEarnedAnimation(
              stars: appProvider.earnedStars,
              onDismiss: () {
                setState(() {
                  _showStarAnimation = false;
                });
              },
            ),
        ],
      ),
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
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  sentence.text,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    height: 1.5,
                    color: AppTheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (_showTranslation && _currentTranslation != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _currentTranslation!,
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: AudioPlayButton(
              onPressed: _isPlaying ? _stopPlayback : _playCurrentSentence,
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
          const SizedBox(height: 16),
          // 播放录音按钮
          if (_lastRecordingPath != null && !_isRecording)
            Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: (learningStatus == LearningStatus.assessing || _isPlayingRecording)
                    ? null
                    : _playRecording,
                icon: Icon(
                  _isPlayingRecording ? Icons.pause : Icons.play_arrow,
                  size: 24,
                ),
                label: Text(
                  _isPlayingRecording
                      ? '正在播放...'
                      : learningStatus == LearningStatus.assessing
                          ? '评估中...'
                          : '听听你的发音',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _goToNext,
                child: const Text(
                  '下一句',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              )
            else if (appProvider.isRandomLearningMode)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => _showCompletionCelebration(appProvider),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.celebration, size: 24),
                    SizedBox(width: 8),
                    Text(
                      '完成学习',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _LearningCompletedDialog extends StatefulWidget {
  const _LearningCompletedDialog({
    required this.totalSentences,
    required this.onReturnHome,
  });

  final int totalSentences;
  final VoidCallback onReturnHome;

  @override
  State<_LearningCompletedDialog> createState() =>
      _LearningCompletedDialogState();
}

class _LearningCompletedDialogState extends State<_LearningCompletedDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  final _encouragements = [
    '太棒了！你真是英语小达人！🌟',
    '继续保持，你的发音越来越棒了！💪',
    '真是了不起的成就！为你骄傲！🎉',
    '你今天的表现太出色了！🏆',
    '坚持就是胜利，你做到了！⭐',
    '英语学习小能手，继续加油！🚀',
    '每一次练习都在进步！💫',
    '你完成了今天的学习目标，真棒！🎊',
  ];

  late String _randomEncouragement;

  @override
  void initState() {
    super.initState();
    _randomEncouragement = _encouragements[
        DateTime.now().millisecondsSinceEpoch % _encouragements.length];

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(32),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 奖杯图标
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primary.withValues(alpha: 0.8),
                          AppTheme.primary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.emoji_events,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // 标题
                  const Text(
                    '恭喜完成！',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 统计数据
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            const Icon(Icons.menu_book, color: AppTheme.primary),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.totalSentences}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                            const Text(
                              '句子',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 鼓励话语
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _randomEncouragement,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 32),
                  // 返回首页按钮
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: widget.onReturnHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        '返回首页',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
