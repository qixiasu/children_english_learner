import 'package:children_english_learner/models/assessment_result.dart';
import 'package:children_english_learner/services/azure_assessment_service.dart';
import 'package:children_english_learner/services/local_assessment_service.dart';
import 'package:children_english_learner/services/tencent_assessment_service.dart';

enum ApiProvider { azure, google, iflytek, local, tencent }

abstract class SpeechAssessmentService {
  Future<AssessmentResult> assessPronunciation({
    required String referenceText,
    required String audioFilePath,
    String language = 'en-US',
    Map<String, dynamic>? additionalParams,
  });

  Future<void> dispose();
}

// 服务工厂
class AssessmentServiceFactory {
  static SpeechAssessmentService createService(ApiProvider provider) {
    switch (provider) {
      case ApiProvider.azure:
        return AzureAssessmentService();
      case ApiProvider.google:
        throw UnimplementedError('Google assessment service not implemented yet');
      case ApiProvider.iflytek:
        throw UnimplementedError('Iflytek assessment service not implemented yet');
      case ApiProvider.local:
        return LocalAssessmentService();
      case ApiProvider.tencent:
        return TencentAssessmentService();
    }
  }
}