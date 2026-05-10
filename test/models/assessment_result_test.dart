import 'package:children_english_learner/models/assessment_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssessmentResult', () {
    test('PronunciationTip const constructor works', () {
      const tip = PronunciationTip(
        description: 'Test tip',
        type: TipType.pronunciation,
        targetPhoneme: 'a',
        example: 'Example',
      );
      expect(tip.description, equals('Test tip'));
      expect(tip.type, equals(TipType.pronunciation));
      expect(tip.targetPhoneme, equals('a'));
      expect(tip.example, equals('Example'));
    });

    test('AssessmentResult const constructor works', () {
      const result = AssessmentResult(
        overallScore: 85.5,
        pronunciationGrade: 'B',
        tips: [],
        detailedScores: {'accuracy': 85.5},
      );
      expect(result.overallScore, equals(85.5));
      expect(result.pronunciationGrade, equals('B'));
      expect(result.tips, isEmpty);
      expect(result.detailedScores['accuracy'], equals(85.5));
    });
  });
}
