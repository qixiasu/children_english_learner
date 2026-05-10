// test/services/speech_assessment_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/azure_assessment_service.dart';
import 'package:children_english_learner/services/local_assessment_service.dart';
import 'package:children_english_learner/services/tencent_assessment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SpeechAssessmentService Interface', () {
    test('AzureAssessmentService implements SpeechAssessmentService', () {
      final service = AzureAssessmentService();
      expect(service, isA<SpeechAssessmentService>());
    });

    test('LocalAssessmentService implements SpeechAssessmentService', () {
      final service = LocalAssessmentService();
      expect(service, isA<SpeechAssessmentService>());
    });

    test('TencentAssessmentService implements SpeechAssessmentService', () {
      final service = TencentAssessmentService();
      expect(service, isA<SpeechAssessmentService>());
    });

    test('all services can be disposed without error', () async {
      final services = [
        AzureAssessmentService(),
        LocalAssessmentService(),
        TencentAssessmentService(),
      ];

      for (final service in services) {
        await expectLater(service.dispose(), completes);
      }
    });
  });

  group('AssessmentServiceFactory', () {
    test('creates AzureAssessmentService for ApiProvider.azure', () {
      final service = AssessmentServiceFactory.createService(ApiProvider.azure);
      expect(service, isA<AzureAssessmentService>());
    });

    test('creates LocalAssessmentService for ApiProvider.local', () {
      final service = AssessmentServiceFactory.createService(ApiProvider.local);
      expect(service, isA<LocalAssessmentService>());
    });

    test('creates TencentAssessmentService for ApiProvider.tencent', () {
      final service = AssessmentServiceFactory.createService(ApiProvider.tencent);
      expect(service, isA<TencentAssessmentService>());
    });

    test('throws UnimplementedError for ApiProvider.google', () {
      expect(
        () => AssessmentServiceFactory.createService(ApiProvider.google),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('throws UnimplementedError for ApiProvider.iflytek', () {
      expect(
        () => AssessmentServiceFactory.createService(ApiProvider.iflytek),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('all created services return Future from assessPronunciation', () async {
      final providers = [
        ApiProvider.local,
        ApiProvider.tencent,
      ];

      for (final provider in providers) {
        final service = AssessmentServiceFactory.createService(provider);
        final future = service.assessPronunciation(
          referenceText: 'test',
          audioFilePath: '/dev/null',
        );
        expect(future, isA<Future>());
        await service.dispose();
      }
    });
  });

  group('ApiProvider enum', () {
    test('has all expected values', () {
      expect(ApiProvider.values, contains(ApiProvider.azure));
      expect(ApiProvider.values, contains(ApiProvider.google));
      expect(ApiProvider.values, contains(ApiProvider.iflytek));
      expect(ApiProvider.values, contains(ApiProvider.local));
      expect(ApiProvider.values, contains(ApiProvider.tencent));
    });

    test('has exactly 5 providers', () {
      expect(ApiProvider.values.length, 5);
    });
  });
}