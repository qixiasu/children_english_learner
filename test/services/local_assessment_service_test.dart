import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/local_assessment_service.dart';
import 'package:children_english_learner/models/assessment_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalAssessmentService localService;

  setUp(() {
    localService = LocalAssessmentService();
  });

  group('LocalAssessmentService - assessPronunciation', () {
    test('returns valid AssessmentResult for valid input', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'Hello world',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 2.0},
      );

      expect(result, isA<AssessmentResult>());
      expect(result.overallScore, greaterThanOrEqualTo(50.0));
      expect(result.overallScore, lessThanOrEqualTo(95.0));
      expect(['A', 'B', 'C', 'D'], contains(result.pronunciationGrade));
    });

    test('returns encouraging score when recording duration is long', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'The cat is sleeping',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 3.0},
      );

      expect(result.overallScore, greaterThanOrEqualTo(70.0));
    });

    test('returns lower score when recording duration is short', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'Hello',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 0.3},
      );

      expect(result.overallScore, lessThanOrEqualTo(70.0));
    });

    test('uses default duration when not provided', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'Testing',
        audioFilePath: 'test_audio.wav',
      );

      expect(result.overallScore, greaterThanOrEqualTo(50.0));
    });

    test('returns valid detailed scores', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'The quick brown fox',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 2.5},
      );

      expect(result.detailedScores, isNotNull);
      expect(result.detailedScores['accuracy'], isNotNull);
      expect(result.detailedScores['pronunciation'], isNotNull);
      expect(result.detailedScores['completeness'], isNotNull);
      expect(result.detailedScores['fluency'], isNotNull);
    });

    test('grade A or B for score >= 80', () async {
      // Use a long duration to get high score
      final result = await localService.assessPronunciation(
        referenceText: 'Hello world',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 5.0},
      );

      expect(result.pronunciationGrade, anyOf(equals('A'), equals('B')));
    });
  });

  group('LocalAssessmentService - tips generation', () {
    test('tips is never empty', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'Hello world testing',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 2.0},
      );

      expect(result.tips, isNotEmpty);
    });

    test('tips contain pronunciation type', () async {
      final result = await localService.assessPronunciation(
        referenceText: 'Testing pronunciation',
        audioFilePath: 'test_audio.wav',
        additionalParams: {'recordingDuration': 1.5},
      );

      expect(result.tips.any((tip) => tip.type == TipType.pronunciation), isTrue);
    });
  });

  group('LocalAssessmentService - dispose', () {
    test('dispose completes without error', () async {
      await expectLater(localService.dispose(), completes);
    });
  });
}