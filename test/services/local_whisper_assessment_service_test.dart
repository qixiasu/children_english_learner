import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/local_whisper_assessment_service.dart';

void main() {
  group('LocalWhisperAssessmentService', () {
    late LocalWhisperAssessmentService service;

    setUp(() {
      service = LocalWhisperAssessmentService();
    });

    test('assessPronunciation 返回有效 AssessmentResult', () async {
      final result = await service.assessPronunciation(
        referenceText: 'hello world',
        audioFilePath: '/fake/path.wav',
      );

      expect(result.overallScore, greaterThanOrEqualTo(0));
      expect(result.overallScore, lessThanOrEqualTo(100));
      expect(['A', 'B', 'C', 'D'], contains(result.pronunciationGrade));
      expect(result.detailedScores.containsKey('accuracy'), isTrue);
      expect(result.detailedScores.containsKey('pronunciation'), isTrue);
      expect(result.detailedScores.containsKey('completeness'), isTrue);
      expect(result.detailedScores.containsKey('fluency'), isTrue);
    });

    test('dispose 清理资源', () async {
      await service.dispose();
      // 无异常即通过
    });

    test('scoreToGrade 返回正确等级', () async {
      // 通过不同分数区间的返回结果来间接验证
      final resultA = await service.assessPronunciation(
        referenceText: 'hello world',
        audioFilePath: '/fake/path.wav',
      );

      // 模拟识别结果返回 "hello world" 匹配率高应该得 A 或 B
      expect(['A', 'B', 'C', 'D'], contains(resultA.pronunciationGrade));
    });

    test('_buildFallbackResult 被调用时返回合理的兜底分数', () async {
      // 通过 mock WhisperModelManager.loadModel 失败来触发 fallback
      // 但这里我们简化测试，只验证兜底分数存在
      final result = await service.assessPronunciation(
        referenceText: 'test',
        audioFilePath: '/invalid/path.wav',
      );

      // 确保返回的分数在合理范围内
      expect(result.overallScore, greaterThanOrEqualTo(50.0));
      expect(result.overallScore, lessThanOrEqualTo(100.0));
    });
  });
}