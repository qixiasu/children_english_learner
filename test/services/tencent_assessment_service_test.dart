// test/services/tencent_assessment_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:children_english_learner/services/tencent_assessment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TencentAssessmentService', () {
    late TencentAssessmentService service;

    setUp(() {
      service = TencentAssessmentService();
    });

    tearDown(() async {
      await service.dispose();
    });

    test('should create service with default parameters', () {
      expect(service, isNotNull);
    });

    test('should create service with custom parameters', () {
      final customService = TencentAssessmentService(
        evalMode: 0,
        serverType: '16k_zh',
        scoreCoeff: 1.2,
      );
      expect(customService, isNotNull);
      customService.dispose();
    });

    test('dispose completes without error', () async {
      await expectLater(service.dispose(), completes);
    });
  });

  group('TencentAssessmentService constructor parameters', () {
    test('accepts evalMode parameter', () {
      final service = TencentAssessmentService(evalMode: 0);
      expect(service, isNotNull);
      service.dispose();
    });

    test('accepts serverType parameter', () {
      final service = TencentAssessmentService(serverType: '16k_zh');
      expect(service, isNotNull);
      service.dispose();
    });

    test('accepts scoreCoeff parameter', () {
      final service = TencentAssessmentService(scoreCoeff: 1.5);
      expect(service, isNotNull);
      service.dispose();
    });

    test('accepts all parameters together', () {
      final service = TencentAssessmentService(
        evalMode: 2,
        serverType: '16k_en',
        scoreCoeff: 1.2,
      );
      expect(service, isNotNull);
      service.dispose();
    });
  });
}