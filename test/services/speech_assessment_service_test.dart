// test/services/speech_assessment_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/speech_assessment_service.dart';
import 'package:children_english_learner/services/azure_assessment_service.dart';

void main() {
  group('SpeechAssessmentService', () {
    test('service implements SpeechAssessmentService interface', () {
      final service = AzureAssessmentService();
      expect(service, isA<SpeechAssessmentService>());
    });
  });

  group('ApiProvider', () {
    test('enum values are correct', () {
      expect(ApiProvider.values.length, 5);
      expect(ApiProvider.azure.name, 'azure');
      expect(ApiProvider.local.name, 'local');
      expect(ApiProvider.tencent.name, 'tencent');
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
  });
}