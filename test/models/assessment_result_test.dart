import 'package:children_english_learner/models/assessment_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AssessmentResult', () {
    // Test the scoring logic indirectly via fromAzureJson
    group('score to grade conversion', () {
      test('returns A for score >= 90', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 90.0,
          'pronunciationScore': 90.0,
          'completenessScore': 100.0,
          'fluencyScore': 95.0,
          'words': <dynamic>[],
        });
        expect(result.pronunciationGrade, equals('A'));
      });

      test('returns B for 80 <= score < 90', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 85.0,
          'pronunciationScore': 85.0,
          'completenessScore': 100.0,
          'fluencyScore': 90.0,
          'words': <dynamic>[],
        });
        expect(result.pronunciationGrade, equals('B'));
      });

      test('returns C for 70 <= score < 80', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 75.0,
          'pronunciationScore': 75.0,
          'completenessScore': 80.0,
          'fluencyScore': 80.0,
          'words': <dynamic>[],
        });
        expect(result.pronunciationGrade, equals('C'));
      });

      test('returns D for score < 70', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 65.0,
          'pronunciationScore': 65.0,
          'completenessScore': 70.0,
          'fluencyScore': 70.0,
          'words': <dynamic>[],
        });
        expect(result.pronunciationGrade, equals('D'));
      });
    });

    group('tip generation from words', () {
      test('generates no tips when no errors', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 90.0,
          'pronunciationScore': 90.0,
          'completenessScore': 100.0,
          'fluencyScore': 95.0,
          'words': [
            {'errorType': 'None', 'word': 'hello'},
            {'errorType': 'None', 'word': 'world'},
          ],
        });
        expect(result.tips, isEmpty);
      });

      test('generates tip without phoneme when phonemes is null', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 80.0,
          'pronunciationScore': 80.0,
          'completenessScore': 80.0,
          'fluencyScore': 80.0,
          'words': [
            {
              'errorType': 'Mispronunciation',
              'word': 'hello',
              'phonemes': null,
            }
          ],
        });
        expect(result.tips.length, equals(1));
        expect(result.tips.first.targetPhoneme, isNull);
        expect(result.tips.first.example, isNull);
      });

      test('generates tip without phoneme when phonemes is empty', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 80.0,
          'pronunciationScore': 80.0,
          'completenessScore': 80.0,
          'fluencyScore': 80.0,
          'words': [
            {
              'errorType': 'Mispronunciation',
              'word': 'hello',
              'phonemes': <dynamic>[],
            }
          ],
        });
        expect(result.tips.length, equals(1));
        expect(result.tips.first.targetPhoneme, isNull);
      });

      test('generates tip with phoneme when data is valid', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 80.0,
          'pronunciationScore': 80.0,
          'completenessScore': 80.0,
          'fluencyScore': 80.0,
          'words': [
            {
              'errorType': 'Mispronunciation',
              'word': 'hello',
              'phonemes': [
                {'phoneme': 'h'},
              ],
            }
          ],
        });
        expect(result.tips.length, equals(1));
        expect(result.tips.first.targetPhoneme, equals('h'));
        expect(result.tips.first.example, equals('尝试更清晰地发出 h 音'));
      });

      test('handles invalid phoneme structure gracefully', () {
        final result = AssessmentResult.fromAzureJson({
          'accuracyScore': 80.0,
          'pronunciationScore': 80.0,
          'completenessScore': 80.0,
          'fluencyScore': 80.0,
          'words': [
            {
              'errorType': 'Mispronunciation',
              'word': 'hello',
              'phonemes': [
                'not a map',
              ],
            }
          ],
        });
        expect(result.tips.length, equals(1));
        expect(result.tips.first.targetPhoneme, isNull);
      });
    });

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
