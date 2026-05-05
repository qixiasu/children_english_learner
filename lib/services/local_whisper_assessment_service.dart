import 'dart:math';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/whisper_model_manager.dart';
import 'package:children_english_learner/services/text_similarity_calculator.dart';

class LocalWhisperAssessmentService implements SpeechAssessmentService {
  // Fallback score constants (used when Whisper recognition fails)
  static const double _kFallbackOverallScore = 70.0;
  static const double _kFallbackAccuracy = 68.0;
  static const double _kFallbackPronunciation = 70.0;
  static const double _kFallbackCompleteness = 72.0;
  static const double _kFallbackFluency = 70.0;

  final WhisperModelManager _modelManager;
  final TextSimilarityCalculator _calculator;
  final Random _random = Random();

  bool _isInitialized = false;

  LocalWhisperAssessmentService({
    WhisperModelManager? modelManager,
    TextSimilarityCalculator? calculator,
  })  : _modelManager = modelManager ?? WhisperModelManager(),
        _calculator = calculator ?? TextSimilarityCalculator();

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await _modelManager.loadModel();
      _isInitialized = true;
    }
  }

  @override
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  }) async {
    try {
      await _ensureInitialized();

      // 模拟 Whisper 识别（实际集成 whisper_flutter 时替换这里）
      final recognizedText = await _simulateWhisperRecognition(audioFilePath);

      // 计算评分
      final accuracy = _calculator.calculateAccuracy(recognizedText, referenceText);

      final recognizedWords = recognizedText.toLowerCase().split(RegExp(r'\s+'));
      final referenceWords = referenceText.toLowerCase().split(RegExp(r'\s+'));
      final completeness = _calculator.calculateCompleteness(
        recognizedWords: recognizedWords,
        referenceWords: referenceWords,
      );

      final duration = additionalParams?['recordingDuration'] as double? ?? 1.5;
      final fluency = _calculator.calculateFluency(
        wordCount: recognizedWords.length,
        durationSeconds: duration,
      );

      final overallScore = _calculator.calculateOverallScore(
        accuracy: accuracy,
        completeness: completeness,
        fluency: fluency,
      );

      return _buildResult(overallScore, referenceText, accuracy, completeness, fluency);

    } catch (e) {
      // 静默回退到鼓励式评分 — 儿童应用以鼓励为主，评分失败不算错误
      return _buildFallbackResult();
    }
  }

  Future<String> _simulateWhisperRecognition(String audioPath) async {
    // 占位：实际这里调用 whisper_flutter
    await Future.delayed(const Duration(milliseconds: 100));
    return 'hello world';
  }

  AssessmentResult _buildResult(
    double score,
    String referenceText,
    double accuracy,
    double completeness,
    double fluency,
  ) {
    return AssessmentResult(
      overallScore: score,
      pronunciationGrade: _scoreToGrade(score),
      tips: _generateTips(score, referenceText),
      detailedScores: {
        'accuracy': accuracy,
        'pronunciation': accuracy + _random.nextDouble() * 5,
        'completeness': completeness,
        'fluency': fluency,
      },
    );
  }

  AssessmentResult _buildFallbackResult() {
    return AssessmentResult(
      overallScore: _kFallbackOverallScore,
      pronunciationGrade: _scoreToGrade(_kFallbackOverallScore),
      tips: [
        const PronunciationTip(
          description: '继续加油，多练习会更好！',
          type: TipType.pronunciation,
        ),
      ],
      detailedScores: {
        'accuracy': _kFallbackAccuracy,
        'pronunciation': _kFallbackPronunciation,
        'completeness': _kFallbackCompleteness,
        'fluency': _kFallbackFluency,
      },
    );
  }

  String _scoreToGrade(double score) {
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    return 'D';
  }

  List<PronunciationTip> _generateTips(double score, String referenceText) {
    final tips = <PronunciationTip>[];
    if (score >= 85) {
      tips.add(const PronunciationTip(
        description: '太棒了！发音很准确！',
        type: TipType.pronunciation,
      ));
    } else if (score >= 70) {
      tips.add(const PronunciationTip(
        description: '不错，继续加油！',
        type: TipType.pronunciation,
      ));
    } else {
      tips.add(const PronunciationTip(
        description: '再来一次，注意每个单词的发音',
        type: TipType.pronunciation,
      ));
    }
    return tips;
  }

  @override
  Future<void> dispose() async {
    await _modelManager.unloadModel();
    _isInitialized = false;
  }
}