// test/services/speech_assessment_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/azure_assessment_service.dart';

void main() {
  group('SpeechAssessmentService', () {
    test('AssessmentServiceFactory creates Azure service', () {
      final service = AssessmentServiceFactory.createService(ApiProvider.azure);
      expect(service, isA<AzureAssessmentService>());
    });

    test('AssessmentServiceFactory throws for unimplemented providers', () {
      expect(() => AssessmentServiceFactory.createService(ApiProvider.google),
          throwsA(isA<UnimplementedError>()));
      expect(() => AssessmentServiceFactory.createService(ApiProvider.iflytek),
          throwsA(isA<UnimplementedError>()));
    });
  });

  group('AzureAssessmentService', () {
    late AzureAssessmentService service;

    setUp(() {
      service = AzureAssessmentService();
    });

    tearDown(() async {
      await service.dispose();
    });

    test('should create service with correct configuration', () {
      expect(service, isNotNull);
    });

    test('ApiProvider enum values are correct', () {
      expect(ApiProvider.values.length, 5);
      expect(ApiProvider.azure.name, 'azure');
      expect(ApiProvider.google.name, 'google');
      expect(ApiProvider.iflytek.name, 'iflytek');
      expect(ApiProvider.local.name, 'local');
      expect(ApiProvider.localWhisper.name, 'localWhisper');
    });

    test('service implements SpeechAssessmentService interface', () {
      expect(service, isA<SpeechAssessmentService>());
    });
  });
}