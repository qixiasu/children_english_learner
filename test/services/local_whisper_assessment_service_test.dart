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
  });
}