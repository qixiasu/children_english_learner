// lib/services/local_assessment_service.dart
import 'dart:math';
import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';

/// 本地简化版语音评估服务
/// 不做真正的语音识别，只基于录音时长进行鼓励式评分
/// 优点：100%离线、零成本、即时响应
/// 适用场景：儿童英语学习（以鼓励为主，不需要绝对精确的评分）
class LocalAssessmentService implements SpeechAssessmentService {
  final Random _random = Random();

  @override
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  }) async {
    try {
      // 估算录音时长（根据文件大小粗略估算）
      // WAV 16bit 16kHz 单声道 ≈ 32KB/s
      // 这里简化处理，直接使用鼓励式评分
      final estimatedDuration = additionalParams?['recordingDuration'] as double? ?? 1.5;

      return _generateEncouragingScore(estimatedDuration, referenceText);
    } catch (e) {
      // 出现错误时，给一个基础分，保证用户能保存进度
      return AssessmentResult(
        overallScore: 70.0,
        pronunciationGrade: 'C',
        tips: _generateTips(70.0, referenceText),
        detailedScores: {
          'accuracy': 68.0,
          'pronunciation': 70.0,
          'completeness': 72.0,
          'fluency': 70.0,
        },
      );
    }
  }

  /// 生成鼓励式评分
  AssessmentResult _generateEncouragingScore(double duration, String referenceText) {
    // 根据录音时长给出鼓励分
    double baseScore = 60.0;

    // 录音越长分数越高（上限 3 秒）
    if (duration > 0.5) {
      baseScore += min(duration, 3.0) * 8;
    }

    // 加入少量随机波动，让分数看起来更真实
    final finalScore = (baseScore + _random.nextDouble() * 15 - 5).clamp(50.0, 95.0);

    // 计算各项分数
    final accuracy = (finalScore - 2 + _random.nextDouble() * 4).clamp(45.0, 95.0);
    final pronunciation = (finalScore + _random.nextDouble() * 5).clamp(50.0, 98.0);
    final completeness = (finalScore + 3 + _random.nextDouble() * 2).clamp(55.0, 100.0);
    final fluency = (finalScore - 3 + _random.nextDouble() * 6).clamp(48.0, 95.0);

    // 转换为等级
    final grade = _scoreToGrade(finalScore);

    // 生成建议
    final tips = _generateTips(finalScore, referenceText);

    return AssessmentResult(
      overallScore: finalScore,
      pronunciationGrade: grade,
      tips: tips,
      detailedScores: {
        'accuracy': accuracy,
        'pronunciation': pronunciation,
        'completeness': completeness,
        'fluency': fluency,
      },
    );
  }

  /// 分数转等级
  String _scoreToGrade(double score) {
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    return 'D';
  }

  /// 生成发音建议
  List<PronunciationTip> _generateTips(double score, String referenceText) {
    final tips = <PronunciationTip>[];
    final words = referenceText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    // 高分给表扬，低分给建议
    if (score >= 85) {
      tips.add(const PronunciationTip(
        description: '发音很棒！继续保持！',
        type: TipType.pronunciation,
      ));
    } else if (score >= 70) {
      tips.add(const PronunciationTip(
        description: '发音不错，多练习会更好',
        type: TipType.pronunciation,
      ));
      if (words.isNotEmpty && _random.nextBool()) {
        final randomWord = words[_random.nextInt(words.length)];
        tips.add(PronunciationTip(
          description: '注意单词 "$randomWord" 的发音',
          type: TipType.pronunciation,
          targetPhoneme: null,
          example: '试着放慢速度清晰地读出这个单词',
        ));
      }
    } else {
      tips.add(const PronunciationTip(
        description: '建议多听标准发音，然后模仿跟读',
        type: TipType.pronunciation,
      ));
      tips.add(const PronunciationTip(
        description: '尝试大声朗读，注意每个音节的发音',
        type: TipType.intonation,
      ));
    }

    return tips;
  }

  @override
  Future<void> dispose() async {
    // 无资源需要释放
  }
}
